import { createElement } from "lwc";
import LeadScoreDisplay from "c/leadScoreDisplay";
import { getRecord } from "lightning/uiRecordApi";

const FAKE_RECORD_ID = "00Q000000000001AAA";

function buildRecord(score) {
  return {
    id: FAKE_RECORD_ID,
    apiName: "Lead",
    fields: {
      Score__c: {
        value: score,
        displayValue: score === null ? null : String(score)
      }
    }
  };
}

function mountComponent() {
  const element = createElement("c-lead-score-display", {
    is: LeadScoreDisplay
  });
  element.recordId = FAKE_RECORD_ID;
  document.body.appendChild(element);
  return element;
}

async function flush() {
  return Promise.resolve();
}

describe("c-lead-score-display", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("renders Hot badge with tier-hot class when score >= 50", async () => {
    const element = mountComponent();
    getRecord.emit(buildRecord(65));
    await flush();

    const badge = element.shadowRoot.querySelector("span");
    expect(badge.className).toContain("tier-hot");
    expect(badge.textContent).toBe("Hot");
  });

  it("renders Warm badge with tier-warm class when 30 <= score < 50", async () => {
    const element = mountComponent();
    getRecord.emit(buildRecord(35));
    await flush();

    const badge = element.shadowRoot.querySelector("span");
    expect(badge.className).toContain("tier-warm");
    expect(badge.textContent).toBe("Warm");
  });

  it("renders Cold badge with tier-cold class when score < 30", async () => {
    const element = mountComponent();
    getRecord.emit(buildRecord(10));
    await flush();

    const badge = element.shadowRoot.querySelector("span");
    expect(badge.className).toContain("tier-cold");
    expect(badge.textContent).toBe("Cold");
  });

  it("shows fallback message when score is null", async () => {
    const element = mountComponent();
    getRecord.emit(buildRecord(null));
    await flush();

    expect(element.shadowRoot.querySelector("span")).toBeNull();
    const fallback = element.shadowRoot.querySelector("p");
    expect(fallback.textContent).toBe("No score available.");
  });
});
