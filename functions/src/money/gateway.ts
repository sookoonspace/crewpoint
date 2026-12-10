/**
 * How CrewPoint talks to Stripe (Spec #321 Technical Decisions 4, 5; #329).
 * Every Stripe call on the server goes through [PaymentGateway]: Stripe's
 * HTTP API in deployed projects ([StripeGateway]), a fake in tests, and a
 * gateway that refuses everything under the emulators or a `demo-`
 * project, so no automated run can reach Stripe (as the email transport
 * does). Connect Standard accounts and direct charges on them: CrewPoint
 * never sets an application fee, and [StripeGateway] refuses any request
 * that names one.
 */
import {createHmac, timingSafeEqual} from "crypto";
import {defineSecret} from "firebase-functions/params";
import {isTestEnvironment} from "../mail/transport";

/** Per project in Secret Manager; never printed, never sent to the app. */
export const STRIPE_SECRET_KEY = defineSecret("STRIPE_SECRET_KEY");
export const STRIPE_WEBHOOK_SECRET = defineSecret("STRIPE_WEBHOOK_SECRET");

/** The Stripe API version CrewPoint is written against. */
export const STRIPE_API_VERSION = "2024-06-20";

/** What CrewPoint needs to know about a connected account. */
export interface ConnectedAccount {
  id: string;
  chargesEnabled: boolean;
  detailsSubmitted: boolean;
  metadata: Record<string, string>;
}

export interface PaymentGateway {
  /** A new Standard account for an event, tagged with [metadata]. */
  createAccount(args: {metadata: Record<string, string>; idempotencyKey: string}): Promise<ConnectedAccount>;
  retrieveAccount(accountId: string): Promise<ConnectedAccount>;
  /** Stripe's onboarding page for [accountId]. */
  createAccountLink(args: {accountId: string; refreshUrl: string; returnUrl: string}): Promise<{url: string}>;
}

export class GatewayRefused extends Error {}

/** Stripe answered with an error ([status] is its HTTP status). */
export class StripeError extends Error {
  constructor(readonly path: string, readonly status: number, detail: string) {
    super(`Stripe refused ${path} (${status}): ${detail}`);
  }

  /**
   * A 4xx answer: Stripe checked the request and did nothing. A 5xx or a
   * lost connection may have done it, so the same idempotency key must be
   * used again.
   */
  get refused(): boolean {
    return this.status >= 400 && this.status < 500;
  }
}

/** Flattens [params] into Stripe's form encoding (`metadata[eventId]=…`). */
export function formEncode(params: Record<string, unknown>, prefix = ""): string[] {
  const out: string[] = [];
  for (const [k, v] of Object.entries(params)) {
    if (v === undefined || v === null) continue;
    const key = prefix ? `${prefix}[${k}]` : k;
    if (/application_fee/.test(key)) throw new Error("CrewPoint never sets an application fee");
    if (typeof v === "object") out.push(...formEncode(v as Record<string, unknown>, key));
    else out.push(`${encodeURIComponent(key)}=${encodeURIComponent(String(v))}`);
  }
  return out;
}

const accountOf = (raw: Record<string, unknown>): ConnectedAccount => ({
  id: String(raw.id ?? ""),
  chargesEnabled: raw.charges_enabled === true,
  detailsSubmitted: raw.details_submitted === true,
  metadata: (raw.metadata ?? {}) as Record<string, string>,
});

/** Stripe's HTTP API (https://docs.stripe.com/api). */
export class StripeGateway implements PaymentGateway {
  constructor(
    private readonly secretKey: string,
    private readonly fetchFn: typeof fetch = fetch,
  ) {}

  private async call(method: "GET" | "POST", path: string, params: Record<string, unknown> = {},
    idempotencyKey?: string): Promise<Record<string, unknown>> {
    const body = formEncode(params).join("&");
    const response = await this.fetchFn(`https://api.stripe.com/v1/${path}${method === "GET" && body ? `?${body}` : ""}`, {
      method,
      headers: {
        "Authorization": `Bearer ${this.secretKey}`,
        "Stripe-Version": STRIPE_API_VERSION,
        ...(method === "POST" ? {"Content-Type": "application/x-www-form-urlencoded"} : {}),
        ...(idempotencyKey ? {"Idempotency-Key": idempotencyKey} : {}),
      },
      ...(method === "POST" ? {body} : {}),
    });
    const json = await response.json().catch(() => ({})) as Record<string, unknown>;
    if (!response.ok) {
      const error = (json.error ?? {}) as {message?: string; code?: string};
      throw new StripeError(path, response.status, `${error.code ?? ""} ${error.message ?? ""}`);
    }
    return json;
  }

  async createAccount({metadata, idempotencyKey}: {metadata: Record<string, string>; idempotencyKey: string}) {
    return accountOf(await this.call("POST", "accounts", {type: "standard", metadata}, idempotencyKey));
  }

  async retrieveAccount(accountId: string) {
    return accountOf(await this.call("GET", `accounts/${encodeURIComponent(accountId)}`));
  }

  async createAccountLink({accountId, refreshUrl, returnUrl}: {accountId: string; refreshUrl: string; returnUrl: string}) {
    const link = await this.call("POST", "account_links", {
      account: accountId, refresh_url: refreshUrl, return_url: returnUrl, type: "account_onboarding",
    });
    return {url: String(link.url ?? "")};
  }
}

/** Reaches nothing. The default under the emulators and `demo-` projects. */
export class RefusingGateway implements PaymentGateway {
  private refuse(): never {
    throw new GatewayRefused("Stripe is never called from emulators or demo projects");
  }
  async createAccount(): Promise<ConnectedAccount> {
    return this.refuse();
  }
  async retrieveAccount(): Promise<ConnectedAccount> {
    return this.refuse();
  }
  async createAccountLink(): Promise<{url: string}> {
    return this.refuse();
  }
}

let gatewayOverride: PaymentGateway | null = null;
let webhookSecretOverride: string | null = null;

/** Tests only: the gateway and webhook secret to use, or null for the default. */
export function useGatewayForTests(gateway: PaymentGateway | null, webhookSecret: string | null = null): void {
  gatewayOverride = gateway;
  webhookSecretOverride = webhookSecret;
}

/** The gateway for this environment: never a real one under test. */
export function paymentGateway(): PaymentGateway {
  if (gatewayOverride) return gatewayOverride;
  return isTestEnvironment() ? new RefusingGateway() : new StripeGateway(STRIPE_SECRET_KEY.value());
}

/** The webhook signing secret, or null where none may be used. */
export function webhookSecret(): string | null {
  if (webhookSecretOverride !== null) return webhookSecretOverride;
  return isTestEnvironment() ? null : STRIPE_WEBHOOK_SECRET.value();
}

/** How old a signed webhook may be, as Stripe's libraries default to. */
export const SIGNATURE_TOLERANCE_SECONDS = 300;

/**
 * Whether [header] (`Stripe-Signature`: `t=…,v1=…`) signs [payload] with
 * [secret] within the tolerance of [nowSeconds]
 * (https://docs.stripe.com/webhooks#verify-manually).
 */
export function verifyStripeSignature(payload: string, header: string | undefined, secret: string,
  nowSeconds: number): boolean {
  if (!header || !secret) return false;
  const parts = header.split(",").map((p) => p.trim().split("="));
  const t = Number(parts.find(([k]) => k === "t")?.[1]);
  const signatures = parts.filter(([k]) => k === "v1").map(([, v]) => v ?? "");
  if (!Number.isFinite(t) || signatures.length === 0) return false;
  if (Math.abs(nowSeconds - t) > SIGNATURE_TOLERANCE_SECONDS) return false;
  const expected = Buffer.from(createHmac("sha256", secret).update(`${t}.${payload}`).digest("hex"));
  return signatures.some((s) => {
    const given = Buffer.from(s);
    return given.length === expected.length && timingSafeEqual(given, expected);
  });
}

/** A `Stripe-Signature` header for [payload], as Stripe makes one (tests). */
export function signStripePayload(payload: string, secret: string, nowSeconds: number): string {
  const v1 = createHmac("sha256", secret).update(`${nowSeconds}.${payload}`).digest("hex");
  return `t=${nowSeconds},v1=${v1}`;
}
