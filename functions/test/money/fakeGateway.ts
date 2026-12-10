/**
 * A [PaymentGateway] for tests (#329): records every call, keeps accounts
 * in memory, and makes webhook requests signed as Stripe signs them.
 */
import {ConnectedAccount, PaymentGateway, signStripePayload, StripeError} from '../../src/money/gateway';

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

  async createAccount(args: {metadata: Record<string, string>; idempotencyKey: string}) {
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
