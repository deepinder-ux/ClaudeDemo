import { LightningElement, api, wire } from "lwc";
import { getRecord, getFieldValue } from "lightning/uiRecordApi";
import HEALTH_SCORE_FIELD from "@salesforce/schema/Account.Health_Score__c";

const GREEN_THRESHOLD = 80;
const YELLOW_THRESHOLD = 50;

export default class AccountHealthBadge extends LightningElement {
  @api recordId;

  @wire(getRecord, { recordId: "$recordId", fields: [HEALTH_SCORE_FIELD] })
  account;

  get loading() {
    return !this.account || (!this.account.data && !this.account.error);
  }

  get hasError() {
    return Boolean(this.account && this.account.error);
  }

  get errorMessage() {
    return "Unable to load Health Score. Please refresh or contact your administrator.";
  }

  get score() {
    return getFieldValue(this.account.data, HEALTH_SCORE_FIELD);
  }

  get hasScore() {
    return this.score !== null && this.score !== undefined;
  }

  get tier() {
    if (!this.hasScore) {
      return "none";
    }
    if (this.score >= GREEN_THRESHOLD) {
      return "green";
    }
    if (this.score >= YELLOW_THRESHOLD) {
      return "yellow";
    }
    return "red";
  }

  get tierLabel() {
    switch (this.tier) {
      case "green":
        return "Healthy";
      case "yellow":
        return "At Risk";
      case "red":
        return "Critical";
      default:
        return "Not Calculated";
    }
  }

  get badgeClass() {
    return `slds-badge tier-${this.tier}`;
  }
}
