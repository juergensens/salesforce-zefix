import { LightningElement, api } from "lwc";
import { FlowAttributeChangeEvent } from "lightning/flowSupport";
import search from "@salesforce/apex/ZefixSearchController.search";
import detail from "@salesforce/apex/ZefixSearchController.detail";
import detailByUid from "@salesforce/apex/ZefixSearchController.detailByUid";
import { LABELS, format } from "c/zefixI18n";

export const MIN_LENGTH = 3;

/** CHE + 9 digits in any spelling (CHE-101.889.707, CHE101889707, che 101 889 707). */
export function asUid(value) {
  const compact = String(value === null || value === undefined ? "" : value)
    .toUpperCase()
    .replace(/[^A-Z0-9]/g, "");
  return compact.startsWith("CHE") && compact.length === 12 ? compact : null;
}

function firstCompany(json) {
  try {
    const parsed = JSON.parse(json);
    const company = Array.isArray(parsed) ? parsed[0] : parsed;
    return company && typeof company === "object" ? company : null;
  } catch {
    return null;
  }
}

function text(v) {
  return v === null || v === undefined ? "" : String(v).trim();
}

function errorMessage(e, fallback) {
  return (e && e.body && e.body.message) || (e && e.message) || fallback;
}

/**
 * Search box + hit list for one flow screen. Searches Zefix by company name,
 * lets the user pick a hit and loads that company's detail right away, so the
 * next flow element can update or create the Account without a second callout.
 */
export default class ZefixCompanySearch extends LightningElement {
  @api label;
  @api companyName;
  @api uid;
  @api autoSearch = false;
  @api required = false;
  @api namedCredential;
  @api messageWhenValueMissing;

  @api searchTerm;
  @api selectedEhraid;
  @api selectedUid;
  @api selectedName;
  @api detailJson;

  term = "";
  onlyActive = true;
  resultJson;
  searching = false;
  loadingDetail = false;
  error;
  notice;
  _requestNo = 0;
  _activeOnly;
  _preloadedEhraid;
  _preloadedDetail;

  labels = LABELS;

  /** Boolean input without a forced false default: unset means "only active". */
  @api
  get activeOnly() {
    return this._activeOnly;
  }
  set activeOnly(value) {
    this._activeOnly = value;
  }

  connectedCallback() {
    this.term = text(this.companyName);
    this.onlyActive =
      this._activeOnly === undefined || this._activeOnly === null
        ? true
        : this._activeOnly !== false;
    // A valid UID wins over the name: load the register entry directly.
    if (asUid(this.uid)) {
      this.lookupByUid(asUid(this.uid), true);
    } else if (this.autoSearch && this.term.length >= MIN_LENGTH) {
      this.runSearch();
    }
  }

  handleTermChange(event) {
    this.term = event.target.value;
    this.error = undefined;
    this.notice = undefined;
  }

  handleKeyDown(event) {
    if (event.key === "Enter") {
      event.preventDefault();
      this.runSearch();
    }
  }

  handleActiveOnly(event) {
    this.onlyActive = event.target.checked;
  }

  async runSearch() {
    const term = text(this.term);
    if (asUid(term)) {
      this.lookupByUid(asUid(term), false);
      return;
    }
    if (term.length < MIN_LENGTH) {
      this.error = format(LABELS.searchMinLength, MIN_LENGTH);
      return;
    }
    const requestNo = ++this._requestNo;
    this.error = undefined;
    this.searching = true;
    this.resultJson = undefined;
    this.publishSelection(null);
    this.publish("searchTerm", term);
    try {
      const json = await search({
        namedCredential: this.namedCredential,
        companyName: term,
        activeOnly: this.onlyActive,
        canton: null
      });
      if (requestNo !== this._requestNo) {
        return;
      }
      this.resultJson = json || "[]";
    } catch (e) {
      if (requestNo === this._requestNo) {
        this.error = errorMessage(e, LABELS.searchFailed);
      }
    } finally {
      if (requestNo === this._requestNo) {
        this.searching = false;
      }
    }
  }

  /**
   * Direct lookup by UID. The detail response doubles as the one-row hit list,
   * so the picker shows the company while the detail is already in hand.
   * When Zefix does not know the UID and a name is available, fall back to it.
   */
  async lookupByUid(uid, fallbackToName) {
    const requestNo = ++this._requestNo;
    this.error = undefined;
    this.searching = true;
    this.resultJson = undefined;
    this.publishSelection(null);
    this.publish("searchTerm", uid);
    try {
      const json = await detailByUid({
        namedCredential: this.namedCredential,
        uid
      });
      if (requestNo !== this._requestNo) {
        return;
      }
      const company = firstCompany(json);
      this._preloadedEhraid = company ? text(company.ehraid) : null;
      this._preloadedDetail = json;
      this.resultJson = JSON.stringify(company ? [company] : []);
      if (!company) {
        this.error = format(LABELS.searchUidUnknown, uid);
      }
    } catch (e) {
      if (requestNo !== this._requestNo) {
        return;
      }
      if (fallbackToName && text(this.term).length >= MIN_LENGTH) {
        this.searching = false;
        this.notice = format(LABELS.searchUidFallback, uid);
        this.runSearch();
        return;
      }
      this.error = errorMessage(e, LABELS.searchDetailFailed);
    } finally {
      if (requestNo === this._requestNo) {
        this.searching = false;
      }
    }
  }

  handleSelect(event) {
    const row = event.detail;
    this.publishSelection(row);
    if (!row || !row.ehraid) {
      return;
    }
    if (row.ehraid === this._preloadedEhraid && this._preloadedDetail) {
      this.publish("detailJson", this._preloadedDetail);
      return;
    }
    this.fetchDetail(row.ehraid);
  }

  async fetchDetail(ehraid) {
    const requestNo = ++this._requestNo;
    this.loadingDetail = true;
    this.error = undefined;
    try {
      const json = await detail({
        namedCredential: this.namedCredential,
        ehraid
      });
      if (requestNo !== this._requestNo) {
        return;
      }
      this.publish("detailJson", json);
    } catch (e) {
      if (requestNo === this._requestNo) {
        this.error = errorMessage(e, LABELS.searchDetailFailed);
      }
    } finally {
      if (requestNo === this._requestNo) {
        this.loadingDetail = false;
      }
    }
  }

  publishSelection(row) {
    this.publish("selectedEhraid", row ? row.ehraid : null);
    this.publish("selectedUid", row ? row.uid : null);
    this.publish("selectedName", row ? row.name : null);
    this.publish("detailJson", null);
  }

  publish(name, value) {
    if (this[name] !== value) {
      this[name] = value;
      this.dispatchEvent(new FlowAttributeChangeEvent(name, value));
    }
  }

  @api
  validate() {
    if (this.loadingDetail) {
      return {
        isValid: false,
        errorMessage: LABELS.searchDetailPending
      };
    }
    if (this.required && !(this.selectedEhraid && this.detailJson)) {
      return {
        isValid: false,
        errorMessage:
          this.messageWhenValueMissing || LABELS.searchMissingSelection
      };
    }
    return { isValid: true };
  }

  /** Unset uses the translated default; an empty string hides the label. */
  get displayLabel() {
    return this.label === undefined || this.label === null
      ? LABELS.searchTitle
      : this.label;
  }

  get searchDisabled() {
    return (
      this.searching ||
      (text(this.term).length < MIN_LENGTH && !asUid(this.term))
    );
  }

  get busy() {
    return this.searching || this.loadingDetail;
  }

  get hasResults() {
    return this.resultJson !== undefined && !this.searching;
  }

  get selectionHint() {
    if (this.loadingDetail) {
      return LABELS.searchDetailLoading;
    }
    if (this.selectedEhraid && this.detailJson) {
      return format(LABELS.searchSelected, this.selectedName);
    }
    return null;
  }
}
