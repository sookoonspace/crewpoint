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

/** The Stripe API version CrewPoint's v1 calls are written against. */
export const STRIPE_API_VERSION = "2024-06-20";

/**
 * The version for Stripe's v2 API, used only to make accounts (Accounts
 * v2, which Stripe requires of new platforms). Accounts made this way work
 * with every v1 call and still send v1 `account.updated` events.
 */
export const STRIPE_V2_API_VERSION = "2026-11-18.endive";

/** What CrewPoint needs to know about a connected account. */
export interface ConnectedAccount {
  id: string;
  chargesEnabled: boolean;
  detailsSubmitted: boolean;
  metadata: Record<string, string>;
}

/** The countries an event's Stripe account may be in (CrewPoint's launch countries). */
export const STRIPE_COUNTRIES = ["US", "CA", "GB"] as const;
export type StripeCountry = typeof STRIPE_COUNTRIES[number];

export interface CreateAccountArgs {
  metadata: Record<string, string>;
  idempotencyKey: string;
  country: StripeCountry;
}

/** One line on a payment page: its name and amount in cents. */
export interface CheckoutLine {
  name: string;
  amount: number;
}

export interface CreateCheckoutArgs {
  /** The event's connected account; the page and payment are on it. */
  accountId: string;
  currency: string;
  lines: CheckoutLine[];
  /** `eventId`, `registrationId`, `project`, on the page and its payment. */
  metadata: Record<string, string>;
  successUrl: string;
  cancelUrl: string;
  /** Seconds since the epoch, 30 minutes to 24 hours ahead. */
  expiresAt: number;
  idempotencyKey: string;
  customerEmail: string | null;
}

/** A Stripe Checkout session, as CrewPoint needs it. */
export interface CheckoutSession {
  id: string;
  url: string | null;
  status: "open" | "complete" | "expired";
  /** `paid` once the card payment went through. */
  paymentStatus: string;
  amountTotal: number;
  paymentIntent: string | null;
}

export interface CreateRefundArgs {
  /** The account the payment was made on. */
  accountId: string;
  paymentIntent: string;
  /** Cents; at most what is left of the payment. */
  amount: number;
  /** `eventId`, `registrationId`, `project`, `refundKey`, so the webhook knows it (#334). */
  metadata: Record<string, string>;
  idempotencyKey: string;
}

/** A Stripe refund, as CrewPoint needs it. */
export interface StripeRefund {
  id: string;
  /** `pending`, `succeeded`, `failed`, `requires_action` or `canceled`. */
  status: string;
  amount: number;
}

export interface PaymentGateway {
  /**
   * A new Standard account for an event, tagged with [metadata], in
   * [country] (ISO code; Stripe can never change it).
   */
  createAccount(args: CreateAccountArgs): Promise<ConnectedAccount>;
  retrieveAccount(accountId: string): Promise<ConnectedAccount>;
  /** Stripe's onboarding page for [accountId]. */
  createAccountLink(args: {accountId: string; refreshUrl: string; returnUrl: string}): Promise<{url: string}>;
  /** A hosted payment page on the event's account (direct charge, no application fee). */
  createCheckoutSession(args: CreateCheckoutArgs): Promise<CheckoutSession>;
  /** Closes an open payment page; Stripe refuses one already paid. */
  expireCheckoutSession(accountId: string, sessionId: string): Promise<CheckoutSession>;
  retrieveCheckoutSession(accountId: string, sessionId: string): Promise<CheckoutSession>;
  /** Refunds part or all of a card payment to the original card (#333). */
  createRefund(args: CreateRefundArgs): Promise<StripeRefund>;
}

/** A Checkout session from Stripe's JSON. */
export function sessionOf(raw: Record<string, unknown>): CheckoutSession {
  const status = raw.status === "complete" || raw.status === "expired" ? raw.status : "open";
  const intent = raw.payment_intent;
  return {
    id: String(raw.id ?? ""),
    url: typeof raw.url === "string" ? raw.url : null,
    status,
    paymentStatus: String(raw.payment_status ?? ""),
    amountTotal: typeof raw.amount_total === "number" ? raw.amount_total : 0,
    paymentIntent: typeof intent === "string" ? intent :
      intent && typeof intent === "object" ? String((intent as {id?: unknown}).id ?? "") || null : null,
  };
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

/** [params] as JSON for Stripe's v2 API, refusing any application fee. */
export function jsonBody(params: Record<string, unknown>): string {
  const check = (value: unknown): void => {
    if (!value || typeof value !== "object") return;
    for (const [k, v] of Object.entries(value)) {
      if (/application_fee/.test(k)) throw new Error("CrewPoint never sets an application fee");
      check(v);
    }
  };
  check(params);
  return JSON.stringify(params);
}

const accountOf =(raw: Record<string, unknown>): ConnectedAccount => ({
  id: String(raw.id ?? ""),
  chargesEnabled: raw.charges_enabled === true,
  detailsSubmitted: raw.details_submitted === true,
  metadata: (raw.metadata ?? {}) as Record<string, string>,
});

/** Stripe's answer as JSON, or a [StripeError] with its status. */
async function answer(path: string, response: Response): Promise<Record<string, unknown>> {
  const json = await response.json().catch(() => ({})) as Record<string, unknown>;
  if (!response.ok) {
    const error = (json.error ?? {}) as {message?: string; code?: string};
    throw new StripeError(path, response.status, `${error.code ?? ""} ${error.message ?? ""}`);
  }
  return json;
}

/** Stripe's HTTP API (https://docs.stripe.com/api). */
export class StripeGateway implements PaymentGateway {
  constructor(
    private readonly secretKey: string,
    private readonly fetchFn: typeof fetch = fetch,
  ) {}

  private async call(method: "GET" | "POST", path: string, params: Record<string, unknown> = {},
    idempotencyKey?: string, account?: string): Promise<Record<string, unknown>> {
    const body = formEncode(params).join("&");
    const response = await this.fetchFn(`https://api.stripe.com/v1/${path}${method === "GET" && body ? `?${body}` : ""}`, {
      method,
      headers: {
        "Authorization": `Bearer ${this.secretKey}`,
        "Stripe-Version": STRIPE_API_VERSION,
        ...(method === "POST" ? {"Content-Type": "application/x-www-form-urlencoded"} : {}),
        ...(idempotencyKey ? {"Idempotency-Key": idempotencyKey} : {}),
        // On the event's own account (Connect direct charges).
        ...(account ? {"Stripe-Account": account} : {}),
      },
      ...(method === "POST" ? {body} : {}),
    });
    return answer(path, response);
  }

  /** A POST to Stripe's v2 API (JSON, its own version). */
  private async callV2(path: string, params: Record<string, unknown>, idempotencyKey: string) {
    const response = await this.fetchFn(`https://api.stripe.com/v2/${path}`, {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${this.secretKey}`,
        "Stripe-Version": STRIPE_V2_API_VERSION,
        "Content-Type": "application/json",
        "Idempotency-Key": idempotencyKey,
      },
      body: jsonBody(params),
    });
    return answer(path, response);
  }

  /**
   * A Standard account in Accounts v2 terms: the organizer's own full
   * Stripe dashboard, Stripe collecting its fees and any losses from them,
   * card payments requested. A new account never takes charges yet.
   */
  async createAccount({metadata, idempotencyKey, country}: CreateAccountArgs) {
    const made = await this.callV2("core/accounts", {
      // Stripe needs the country before the merchant configuration.
      identity: {country: country.toLowerCase()},
      dashboard: "full",
      defaults: {responsibilities: {fees_collector: "stripe", losses_collector: "stripe"}},
      configuration: {merchant: {capabilities: {card_payments: {requested: true}}}},
      metadata,
    }, idempotencyKey);
    return {
      id: String(made.id ?? ""), chargesEnabled: false, detailsSubmitted: false,
      metadata: (made.metadata ?? metadata) as Record<string, string>,
    };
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

  async createCheckoutSession(a: CreateCheckoutArgs) {
    return sessionOf(await this.call("POST", "checkout/sessions", {
      mode: "payment",
      line_items: a.lines.map((l) => ({
        quantity: 1,
        price_data: {currency: a.currency.toLowerCase(), unit_amount: l.amount, product_data: {name: l.name}},
      })),
      metadata: a.metadata,
      payment_intent_data: {metadata: a.metadata},
      client_reference_id: a.metadata.registrationId,
      success_url: a.successUrl,
      cancel_url: a.cancelUrl,
      expires_at: a.expiresAt,
      customer_email: a.customerEmail ?? undefined,
    }, a.idempotencyKey, a.accountId));
  }

  async expireCheckoutSession(accountId: string, sessionId: string) {
    return sessionOf(await this.call("POST", `checkout/sessions/${encodeURIComponent(sessionId)}/expire`,
      {}, undefined, accountId));
  }

  async retrieveCheckoutSession(accountId: string, sessionId: string) {
    return sessionOf(await this.call("GET", `checkout/sessions/${encodeURIComponent(sessionId)}`,
      {}, undefined, accountId));
  }

  async createRefund(a: CreateRefundArgs) {
    const made = await this.call("POST", "refunds", {
      payment_intent: a.paymentIntent, amount: a.amount, metadata: a.metadata, reason: "requested_by_customer",
    }, a.idempotencyKey, a.accountId);
    return {id: String(made.id ?? ""), status: String(made.status ?? ""), amount: typeof made.amount === "number" ? made.amount : a.amount};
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
  async createCheckoutSession(): Promise<CheckoutSession> {
    return this.refuse();
  }
  async expireCheckoutSession(): Promise<CheckoutSession> {
    return this.refuse();
  }
  async retrieveCheckoutSession(): Promise<CheckoutSession> {
    return this.refuse();
  }
  async createRefund(): Promise<StripeRefund> {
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
