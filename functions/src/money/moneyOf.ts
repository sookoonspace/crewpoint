import {systemTemplate} from "../events/templates";
import {MONEY_METHODS, MoneyMethod, MoneySettings, hasPrices, withMoneyDefaults} from "./settings";

/**
 * An event's money settings, with ways to pay it has not chosen taken from
 * its template, then the platform's defaults (Spec #321 Req 15). Pure: no
 * Firestore, so public views can use it.
 */
export function moneyOf(event: FirebaseFirestore.DocumentData | undefined): MoneySettings {
  const template = systemTemplate(String(event?.templateId ?? "blank"));
  return withMoneyDefaults(event?.settings?.money, template?.settings.money);
}

/**
 * The ways to pay families are offered, in order (Req 15): none while the
 * event has no prices, and card only while its Stripe account is Ready.
 */
export function waysToPay(money: MoneySettings, cardReady: boolean): MoneyMethod[] {
  if (!hasPrices(money)) return [];
  return MONEY_METHODS.filter((m) => money.methods[m].on && (m !== "card" || cardReady));
}
