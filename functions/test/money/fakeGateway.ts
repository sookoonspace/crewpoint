/**
 * A [PaymentGateway] for tests (#329): records every call, keeps accounts
 * in memory, and makes webhook requests signed as Stripe signs them.
 */
import {
  CheckoutSession, ConnectedAccount, CreateAccountArgs, CreateCheckoutArgs, CreateRefundArgs, PaymentGateway,
  signStripePayload, StripeError, StripeRefund,
} from '../../src/money/gateway';

export const WEBHOOK_SECRET = 'whsec_test_secret';

export class FakeGateway implements PaymentGateway {
  readonly calls: {op: string; args: unknown}[] = [];
  readonly accounts = new Map<string, ConnectedAccount>();
  private next = 0;
  private createRefusal: number | null = null;

  /** The next account creation fails with Stripe's HTTP [status]. */
  refuseNextCreate(status: number): void {
    this.createRefusal = status;
  }

  async createAccount(args: CreateAccountArgs) {
    this.calls.push({op: 'createAccount', args});
    if (this.createRefusal !== null) {
      const status = this.createRefusal;
      this.createRefusal = null;
      throw new StripeError('accounts', status, 'refused by the fake');
    }
    const id = `acct_${++this.next}`;
    const account = {id, chargesEnabled: false, detailsSubmitted: false, metadata: args.metadata};
    this.accounts.set(id, account);
    return account;
  }

  async retrieveAccount(accountId: string) {
    this.calls.push({op: 'retrieveAccount', args: accountId});
    const account = this.accounts.get(accountId);
    if (!account) throw new Error(`No such account: ${accountId}`);
    return account;
  }

  async createAccountLink(args: {accountId: string; refreshUrl: string; returnUrl: string}) {
    this.calls.push({op: 'createAccountLink', args});
    return {url: `https://connect.stripe.test/setup/${args.accountId}`};
  }

  /** Payment pages by ID, and by idempotency key as Stripe keeps them. */
  readonly sessions = new Map<string, CheckoutSession & {args: CreateCheckoutArgs}>();
  private readonly byKey = new Map<string, string>();
  private nextSession = 0;

  async createCheckoutSession(args: CreateCheckoutArgs) {
    this.calls.push({op: 'createCheckoutSession', args});
    const known = this.byKey.get(args.idempotencyKey);
    if (known) return this.sessions.get(known)!;
    const id = `cs_test_${++this.nextSession}`;
    const amountTotal = args.lines.reduce((s, l) => s + l.amount, 0);
    const session = {
      id, url: `https://checkout.stripe.test/${id}`, status: 'open' as const, paymentStatus: 'unpaid',
      amountTotal, paymentIntent: null, args,
    };
    this.sessions.set(id, session);
    this.byKey.set(args.idempotencyKey, id);
    return session;
  }

  async expireCheckoutSession(accountId: string, sessionId: string) {
    this.calls.push({op: 'expireCheckoutSession', args: {accountId, sessionId}});
    const s = this.sessions.get(sessionId);
    if (!s) throw new StripeError('checkout/sessions', 404, 'resource_missing');
    if (s.status !== 'open') throw new StripeError('checkout/sessions', 400, `session is ${s.status}`);
    s.status = 'expired';
    return s;
  }

  async retrieveCheckoutSession(accountId: string, sessionId: string) {
    this.calls.push({op: 'retrieveCheckoutSession', args: {accountId, sessionId}});
    const s = this.sessions.get(sessionId);
    if (!s) throw new StripeError('checkout/sessions', 404, 'resource_missing');
    return s;
  }

  /** Refunds by ID, and by idempotency key as Stripe keeps them (#333). */
  readonly refunds = new Map<string, StripeRefund & {args: CreateRefundArgs}>();
  private readonly refundKeys = new Map<string, string>();
  private refundRefusal: number | null = null;

  /** The next refund fails with Stripe's HTTP [status]. */
  refuseNextRefund(status: number): void {
    this.refundRefusal = status;
  }

  async createRefund(args: CreateRefundArgs) {
    this.calls.push({op: 'createRefund', args});
    if (this.refundRefusal !== null) {
      const status = this.refundRefusal;
      this.refundRefusal = null;
      throw new StripeError('refunds', status, 'refused by the fake');
    }
    const known = this.refundKeys.get(args.idempotencyKey);
    if (known) return this.refunds.get(known)!;
    const refund = {id: `re_${this.refunds.size + 1}`, status: 'succeeded', amount: args.amount, args};
    this.refunds.set(refund.id, refund);
    this.refundKeys.set(args.idempotencyKey, refund.id);
    return refund;
  }

  /** The family paid on [sessionId]'s page. */
  pay(sessionId: string): CheckoutSession {
    const s = this.sessions.get(sessionId)!;
    s.status = 'complete';
    s.paymentStatus = 'paid';
    s.paymentIntent = `pi_${sessionId}`;
    return s;
  }

  /** A `checkout.session.*` event for [session], on its connected account. */
  static checkoutEvent(type: 'checkout.session.completed' | 'checkout.session.expired',
    session: CheckoutSession & {args: CreateCheckoutArgs}, {id = 'evt_cs_1', created = 2000} = {}) {
    return {
      id, type, created, account: session.args.accountId,
      data: {object: {
        id: session.id, object: 'checkout.session', status: type.endsWith('expired') ? 'expired' : session.status,
        payment_status: session.paymentStatus, amount_total: session.amountTotal,
        payment_intent: session.paymentIntent, metadata: session.args.metadata,
      }},
    };
  }

  /** Stripe finished verifying [accountId] (or stopped). */
  setReady(accountId: string, ready = true): ConnectedAccount {
    const account = {...this.accounts.get(accountId)!, chargesEnabled: ready, detailsSubmitted: true};
    this.accounts.set(accountId, account);
    return account;
  }

  /** A webhook request for [event], signed with [secret] at [nowSeconds]. */
  static request(event: object, {secret = WEBHOOK_SECRET, nowSeconds = Math.floor(Date.now() / 1000)} = {}) {
    const body = JSON.stringify(event);
    return {body, signature: signStripePayload(body, secret, nowSeconds)};
  }

  /** An `account.updated` event as Stripe sends it. */
  static accountUpdated(account: ConnectedAccount, {id = 'evt_1', created = 1000} = {}) {
    return {
      id, type: 'account.updated', created, account: account.id,
      data: {object: {
        id: account.id, object: 'account', charges_enabled: account.chargesEnabled,
        details_submitted: account.detailsSubmitted, metadata: account.metadata,
      }},
    };
  }
}
