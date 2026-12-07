import { LightningElement, api } from "lwc";
import { FlowAttributeChangeEvent } from "lightning/flowSupport";
import {
  LABELS,
  format,
  statusLabel,
  zefixLanguage,
  zefixLink
} from "c/zefixI18n";

const STATUS_CLASSES = {
  ACTIVE: "slds-text-color_success",
  BEING_CANCELLED: "slds-text-color_weak",
  CANCELLED: "slds-text-color_error"
};

// Fixed widths for seat, status and UID; name and legal form share the rest
// and wrap. No header menus (wrap/clip), they only take room.
const STATUS_COLUMN = {
  label: LABELS.status,
  fieldName: "statusLabel",
  type: "text",
  initialWidth: 110,
  hideDefaultActions: true,
  cellAttributes: { class: { fieldName: "statusClass" } }
};

const COLUMNS = [
  {
    label: LABELS.businessName,
    fieldName: "name",
    type: "text",
    wrapText: true,
    hideDefaultActions: true
  },
  {
    label: LABELS.legalForm,
    fieldName: "legalForm",
    type: "text",
    wrapText: true,
    hideDefaultActions: true
  },
  {
    label: LABELS.seat,
    fieldName: "legalSeat",
    type: "text",
    initialWidth: 140,
    wrapText: true,
    hideDefaultActions: true
  },
  STATUS_COLUMN,
  {
    // The UID links to the entry on zefix.ch (no separate link column).
    label: LABELS.uid,
    fieldName: "link",
    type: "url",
    initialWidth: 145,
    hideDefaultActions: true,
    typeAttributes: {
      label: { fieldName: "uid" },
      tooltip: LABELS.open,
      target: "_blank"
    }
  }
];

function text(v) {
  return v === null || v === undefined ? "" : String(v).trim();
}

/** CHE101889707 -> CHE-101.889.707 (same rule as ZefixMapper.normalizeUid). */
export function formatUid(raw) {
  const compact = text(raw)
    .toUpperCase()
    .replace(/[^A-Z0-9]/g, "");
  if (compact.startsWith("CHE") && compact.length === 12) {
    return `CHE-${compact.slice(3, 6)}.${compact.slice(6, 9)}.${compact.slice(9, 12)}`;
  }
  return text(raw);
}

/**
 * Accepts the raw Zefix search body (an array) or a serialised wrapper that
 * contains one array somewhere at its top level (External Services shape).
 */
export function extractCompanies(parsed) {
  if (Array.isArray(parsed)) {
    return parsed;
  }
  if (parsed && typeof parsed === "object") {
    const arrays = Object.values(parsed).filter(Array.isArray);
    if (arrays.length === 1) {
      return arrays[0];
    }
  }
  return null;
}

/** Text in the user's language, else German, else the first one present. */
function localized(names, lang) {
  if (!names || typeof names !== "object") {
    return "";
  }
  return (
    text(names[lang]) ||
    text(names.de) ||
    text(Object.values(names).find((v) => text(v)))
  );
}

export function toRow(company, index, lang = zefixLanguage()) {
  const status = text(company.status).toUpperCase();
  const ehraid = text(company.ehraid);
  const legalForm = company.legalForm || {};
  const uid = formatUid(company.uid);
  return {
    key: ehraid || `row-${index}`,
    ehraid,
    name: text(company.name),
    uid,
    legalSeat: text(company.legalSeat),
    // Full name ("Einzelunternehmen"): short forms such as EIU or ZN are not
    // widely known. The short form is only the fallback.
    legalForm:
      localized(legalForm.name, lang) || localized(legalForm.shortName, lang),
    status,
    statusLabel: statusLabel(status),
    statusClass: STATUS_CLASSES[status] || "",
    link: zefixLink(ehraid, lang, uid)
  };
}

export default class ZefixCompanyPicker extends LightningElement {
  @api label;
  @api autoSelectSingle = false;
  @api required = false;
  @api messageWhenValueMissing;

  @api selectedEhraid;
  @api selectedUid;
  @api selectedName;

  rows = [];
  selectedKeys = [];
  parseError;
  labels = LABELS;

  _json;

  /** The status column only when not every company is active. */
  get columns() {
    return this.rows.every((r) => r.status === "ACTIVE")
      ? COLUMNS.filter((c) => c !== STATUS_COLUMN)
      : COLUMNS;
  }

  @api
  get searchResultJson() {
    return this._json;
  }
  set searchResultJson(value) {
    this._json = value;
    if (this._connected) {
      this.parse(value);
    }
  }

  connectedCallback() {
    // Parse only once all @api inputs (e.g. autoSelectSingle) are set.
    this._connected = true;
    this.parse(this._json);
  }

  parse(value) {
    this.parseError = undefined;
    this.rows = [];
    if (!value || !String(value).trim()) {
      this.publishSelection(null);
      return;
    }
    let companies;
    try {
      companies = extractCompanies(JSON.parse(value));
    } catch {
      this.parseError = LABELS.errorUnreadable;
      this.publishSelection(null);
      return;
    }
    if (!companies) {
      this.parseError = LABELS.errorUnexpectedFormat;
      this.publishSelection(null);
      return;
    }
    const lang = zefixLanguage();
    this.rows = companies
      .map((c, i) => toRow(c, i, lang))
      .sort((a, b) => {
        const activeDiff =
          (a.status === "ACTIVE" ? 0 : 1) - (b.status === "ACTIVE" ? 0 : 1);
        return (
          activeDiff ||
          a.name.localeCompare(b.name, lang) ||
          a.legalSeat.localeCompare(b.legalSeat, lang)
        );
      });

    const keep = this.rows.find(
      (r) => r.ehraid && r.ehraid === this.selectedEhraid
    );
    if (keep) {
      this.selectedKeys = [keep.key];
    } else if (this.autoSelectSingle && this.rows.length === 1) {
      this.selectedKeys = [this.rows[0].key];
      this.publishSelection(this.rows[0]);
    } else {
      this.selectedKeys = [];
      this.publishSelection(null);
    }
  }

  handleRowSelection(event) {
    const row = event.detail.selectedRows[0];
    this.selectedKeys = row ? [row.key] : [];
    this.publishSelection(row || null);
  }

  publishSelection(row) {
    const next = {
      selectedEhraid: row ? row.ehraid : null,
      selectedUid: row ? row.uid : null,
      selectedName: row ? row.name : null
    };
    let changed = false;
    Object.keys(next).forEach((name) => {
      if (this[name] !== next[name]) {
        this[name] = next[name];
        changed = true;
        this.dispatchEvent(new FlowAttributeChangeEvent(name, next[name]));
      }
    });
    if (changed) {
      // For parents that embed the picker (zefixCompanySearch).
      this.dispatchEvent(new CustomEvent("select", { detail: row }));
    }
  }

  @api
  validate() {
    if (this.required && !this.selectedEhraid) {
      return {
        isValid: false,
        errorMessage:
          this.messageWhenValueMissing || LABELS.pickerMissingSelection
      };
    }
    return { isValid: true };
  }

  get hasRows() {
    return this.rows.length > 0;
  }

  get showEmpty() {
    return !this.parseError && !this.hasRows;
  }

  /** Unset uses the translated default; an empty string hides the label. */
  get displayLabel() {
    return this.label === undefined || this.label === null
      ? LABELS.pickerTitle
      : this.label;
  }

  get countLabel() {
    return this.rows.length === 1
      ? LABELS.pickerHitCountOne
      : format(LABELS.pickerHitCount, this.rows.length);
  }
}
