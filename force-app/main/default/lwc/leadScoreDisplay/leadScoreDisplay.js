import { LightningElement, api, wire } from "lwc";
import { getRecord, getFieldValue } from "lightning/uiRecordApi";
import SCORE_FIELD from "@salesforce/schema/Lead.Score__c";

const HOT_THRESHOLD = 50;
const WARM_THRESHOLD = 30;

export default class LeadScoreDisplay extends LightningElement {
  @api recordId;

  @wire(getRecord, { recordId: "$recordId", fields: [SCORE_FIELD] })
  lead;

  get score() {
    return getFieldValue(this.lead.data, SCORE_FIELD);
  }

  get hasScore() {
    return this.score !== null && this.score !== undefined;
  }

  get tier() {
    if (!this.hasScore) {
      return "none";
    }
    if (this.score >= HOT_THRESHOLD) {
      return "hot";
    }
    if (this.score >= WARM_THRESHOLD) {
      return "warm";
    }
    return "cold";
  }

  get tierLabel() {
    switch (this.tier) {
      case "hot":
        return "Hot";
      case "warm":
        return "Warm";
      case "cold":
        return "Cold";
      default:
        return "";
    }
  }

  get badgeClass() {
    return `slds-badge tier-${this.tier}`;
  }
}
