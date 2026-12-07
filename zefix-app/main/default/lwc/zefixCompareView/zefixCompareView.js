import { LightningElement, api } from "lwc";
import { FlowAttributeChangeEvent } from "lightning/flowSupport";
import preview from "@salesforce/apex/ZefixCompareController.preview";
import TIME_ZONE from "@salesforce/i18n/timeZone";
import { LABELS, USER_LOCALE, format, statusLabel } from "c/zefixI18n";

const LONG_TEXT_FIELDS = new Set([
  "Zefix_Purpose__c",
  "Zefix_SogcPublications__c"
]);
const URL_FIELDS = new Set(["Zefix_ExcerptUrl__c"]);

function text(v) {
  return v === null || v === undefined ? "" : String(v).trim();
}

function same(a, b) {
  return (
    text(a).replace(/\s+/g, " ").toLowerCase() ===
    text(b).replace(/\s+/g, " ").toLowerCase()
  );
}

function joinAddress(street, postalCode, city) {
  const line2 = [text(postalCode), text(city)].filter(Boolean).join(" ");
  return [text(street), line2].filter(Boolean).join(", ");
}

/**
 * Compare screen: current Account values on the left, Zefix on the right,
 * one checkbox per override. Outputs applyName / applyAddress.
 */
export default class ZefixCompareView extends LightningElement {
  @api recordId;
  @api applyName = false;
  @api applyAddress = false;

  loading = true;
  error;
  overrides = [];
  zefixFields = [];
  status;
  lastSync;
  showDetails = false;

  labels = LABELS;

  _detailJson;
  _requestNo = 0;

  @api
  get detailJson() {
    return this._detailJson;
  }
  set detailJson(value) {
    this._detailJson = value;
    if (this._connected) {
      this.load();
    }
  }

  connectedCallback() {
    this._connected = true;
    this.load();
  }

  async load() {
    const requestNo = ++this._requestNo;
    this.error = undefined;
    if (!this.recordId || !text(this._detailJson)) {
      this.loading = false;
      this.overrides = [];
      this.zefixFields = [];
      this.error = !this.recordId
        ? LABELS.compareNoRecordId
        : LABELS.compareNoData;
      return;
    }
    this.loading = true;
    try {
      const result = await preview({
        recordId: this.recordId,
        detailJson: this._detailJson
      });
      if (requestNo !== this._requestNo) {
        return;
      }
      this.applyPreview(result);
    } catch (e) {
      if (requestNo !== this._requestNo) {
        return;
      }
      this.error =
        (e && e.body && e.body.message) ||
        (e && e.message) ||
        LABELS.comparePreviewFailed;
      this.overrides = [];
      this.zefixFields = [];
    } finally {
      if (requestNo === this._requestNo) {
        this.loading = false;
      }
    }
  }

  applyPreview(result) {
    const current = result.current || {};
    const p = result.proposal || {};
    this.status = text(p.status).toUpperCase();
    this.lastSync = current.Zefix_LastSync__c;
    this.zefixFields = (result.zefixFields || []).map((f) => ({
      ...f,
      isLong: LONG_TEXT_FIELDS.has(f.apiName),
      isUrl: URL_FIELDS.has(f.apiName)
    }));

    const currentAddress = joinAddress(
      current.BillingStreet,
      current.BillingPostalCode,
      current.BillingCity
    );
    const proposedAddress = joinAddress(
      p.proposedStreet,
      p.proposedPostalCode,
      p.proposedCity
    );

    this.overrides = [
      this.buildOverride(
        "applyName",
        LABELS.businessName,
        current.Name,
        p.proposedName
      ),
      this.buildOverride(
        "applyAddress",
        LABELS.compareBillingAddress,
        currentAddress,
        proposedAddress
      )
    ];
    this.overrides.forEach((o) => this.publish(o.key, o.apply));
  }

  buildOverride(key, label, currentValue, proposedValue) {
    const cur = text(currentValue);
    const prop = text(proposedValue);
    const identical = prop !== "" && same(cur, prop);
    const available = prop !== "" && !identical;
    // Pre-tick when the Account has nothing yet; conflicts stay unticked.
    const apply = available && cur === "";
    return {
      key,
      label,
      current: cur || "–",
      proposed: prop || "–",
      identical,
      available,
      apply,
      rowClass: identical
        ? "slds-text-color_weak"
        : available && cur !== ""
          ? "conflict"
          : ""
    };
  }

  handleToggle(event) {
    const key = event.target.dataset.key;
    const checked = event.target.checked;
    this.overrides = this.overrides.map((o) => {
      return o.key === key ? { ...o, apply: checked } : o;
    });
    this.publish(key, checked);
  }

  publish(name, value) {
    const next = value === true;
    if (this[name] !== next) {
      this[name] = next;
      this.dispatchEvent(new FlowAttributeChangeEvent(name, next));
    }
  }

  toggleDetails() {
    this.showDetails = !this.showDetails;
  }

  get statusWarning() {
    if (!this.status || this.status === "ACTIVE") {
      return null;
    }
    return format(LABELS.compareStatusWarning, statusLabel(this.status));
  }

  get hasOverrides() {
    return this.overrides.length > 0;
  }

  get detailsLabel() {
    return this.showDetails
      ? LABELS.compareHideFields
      : format(LABELS.compareShowFields, this.zefixFields.length);
  }

  get detailsIcon() {
    return this.showDetails ? "utility:chevronup" : "utility:chevrondown";
  }

  get syncHint() {
    if (!this.lastSync) {
      return LABELS.compareFirstSync;
    }
    const when = new Intl.DateTimeFormat(USER_LOCALE, {
      dateStyle: "medium",
      timeStyle: "short",
      timeZone: TIME_ZONE
    }).format(new Date(this.lastSync));
    return format(LABELS.compareLastSync, when);
  }
}
