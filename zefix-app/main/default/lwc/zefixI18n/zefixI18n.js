/**
 * Custom labels and formatting helpers shared by the Zefix components.
 * Texts live in Custom Labels (master: English) with DE/FR/IT translations.
 */
import LANG from "@salesforce/i18n/lang";
import LOCALE from "@salesforce/i18n/locale";
import businessName from "@salesforce/label/c.Zefix_BusinessName";
import compareAlwaysUpdated from "@salesforce/label/c.Zefix_Compare_AlwaysUpdated";
import compareBillingAddress from "@salesforce/label/c.Zefix_Compare_BillingAddress";
import compareColApply from "@salesforce/label/c.Zefix_Compare_ColApply";
import compareColCurrent from "@salesforce/label/c.Zefix_Compare_ColCurrent";
import compareColField from "@salesforce/label/c.Zefix_Compare_ColField";
import compareColZefix from "@salesforce/label/c.Zefix_Compare_ColZefix";
import compareFirstSync from "@salesforce/label/c.Zefix_Compare_FirstSync";
import compareHideFields from "@salesforce/label/c.Zefix_Compare_HideFields";
import compareIdentical from "@salesforce/label/c.Zefix_Compare_Identical";
import compareLastSync from "@salesforce/label/c.Zefix_Compare_LastSync";
import compareLoading from "@salesforce/label/c.Zefix_Compare_Loading";
import compareNoData from "@salesforce/label/c.Zefix_Compare_NoData";
import compareNoRecordId from "@salesforce/label/c.Zefix_Compare_NoRecordId";
import comparePreviewFailed from "@salesforce/label/c.Zefix_Compare_PreviewFailed";
import compareShowFields from "@salesforce/label/c.Zefix_Compare_ShowFields";
import compareStatusWarning from "@salesforce/label/c.Zefix_Compare_StatusWarning";
import errorUnexpectedFormat from "@salesforce/label/c.Zefix_Error_UnexpectedFormat";
import errorUnreadable from "@salesforce/label/c.Zefix_Error_Unreadable";
import legalForm from "@salesforce/label/c.Zefix_LegalForm";
import open from "@salesforce/label/c.Zefix_Open";
import pickerEmpty from "@salesforce/label/c.Zefix_Picker_Empty";
import pickerHitCount from "@salesforce/label/c.Zefix_Picker_HitCount";
import pickerHitCountOne from "@salesforce/label/c.Zefix_Picker_HitCountOne";
import pickerMissingSelection from "@salesforce/label/c.Zefix_Picker_MissingSelection";
import pickerTitle from "@salesforce/label/c.Zefix_Picker_Title";
import required from "@salesforce/label/c.Zefix_Required";
import searchActiveOnly from "@salesforce/label/c.Zefix_Search_ActiveOnly";
import searchBusy from "@salesforce/label/c.Zefix_Search_Busy";
import searchButton from "@salesforce/label/c.Zefix_Search_Button";
import searchDetailFailed from "@salesforce/label/c.Zefix_Search_DetailFailed";
import searchDetailLoading from "@salesforce/label/c.Zefix_Search_DetailLoading";
import searchDetailPending from "@salesforce/label/c.Zefix_Search_DetailPending";
import searchFailed from "@salesforce/label/c.Zefix_Search_Failed";
import searchInputLabel from "@salesforce/label/c.Zefix_Search_InputLabel";
import searchMinLength from "@salesforce/label/c.Zefix_Search_MinLength";
import searchMissingSelection from "@salesforce/label/c.Zefix_Search_MissingSelection";
import searchPlaceholder from "@salesforce/label/c.Zefix_Search_Placeholder";
import searchSelected from "@salesforce/label/c.Zefix_Search_Selected";
import searchTitle from "@salesforce/label/c.Zefix_Search_Title";
import searchUidFallback from "@salesforce/label/c.Zefix_Search_UidFallback";
import searchUidUnknown from "@salesforce/label/c.Zefix_Search_UidUnknown";
import seat from "@salesforce/label/c.Zefix_Seat";
import status from "@salesforce/label/c.Zefix_Status";
import statusActive from "@salesforce/label/c.Zefix_Status_Active";
import statusBeingCancelled from "@salesforce/label/c.Zefix_Status_BeingCancelled";
import statusCancelled from "@salesforce/label/c.Zefix_Status_Cancelled";
import uid from "@salesforce/label/c.Zefix_Uid";

export const LABELS = {
  businessName,
  compareAlwaysUpdated,
  compareBillingAddress,
  compareColApply,
  compareColCurrent,
  compareColField,
  compareColZefix,
  compareFirstSync,
  compareHideFields,
  compareIdentical,
  compareLastSync,
  compareLoading,
  compareNoData,
  compareNoRecordId,
  comparePreviewFailed,
  compareShowFields,
  compareStatusWarning,
  errorUnexpectedFormat,
  errorUnreadable,
  legalForm,
  open,
  pickerEmpty,
  pickerHitCount,
  pickerHitCountOne,
  pickerMissingSelection,
  pickerTitle,
  required,
  searchActiveOnly,
  searchBusy,
  searchButton,
  searchDetailFailed,
  searchDetailLoading,
  searchDetailPending,
  searchFailed,
  searchInputLabel,
  searchMinLength,
  searchMissingSelection,
  searchPlaceholder,
  searchSelected,
  searchTitle,
  searchUidFallback,
  searchUidUnknown,
  seat,
  status,
  statusActive,
  statusBeingCancelled,
  statusCancelled,
  uid
};

/** Replaces {0}, {1} … like String.format in Apex. */
export function format(template, ...args) {
  return String(
    template === null || template === undefined ? "" : template
  ).replace(/\{(\d+)\}/g, (match, i) => {
    const value = args[i];
    return value === null || value === undefined ? match : String(value);
  });
}

/** de, fr, it or en: the zefix.ch language closest to the user's. */
export function zefixLanguage(lang = LANG) {
  const code = String(lang || "")
    .slice(0, 2)
    .toLowerCase();
  return ["de", "fr", "it", "en"].includes(code) ? code : "de";
}

export const USER_LOCALE = LOCALE;

/** Link to the company on zefix.ch in the user's language. */
export function zefixLink(ehraid, lang = LANG, rawUid = "") {
  const base = `https://www.zefix.ch/${zefixLanguage(lang)}/search/entity`;
  if (ehraid) {
    return `${base}/list/firm/${ehraid}`;
  }
  // Same fallback as the Zefix_Link__c formula: search by UID.
  const compactUid = String(rawUid || "").replace(/[^A-Za-z0-9]/g, "");
  return compactUid ? `${base}/list?name=${compactUid}&directLink=true` : "";
}

/** Translated text of a Zefix status (ACTIVE, BEING_CANCELLED, CANCELLED). */
export function statusLabel(zefixStatus) {
  return (
    {
      ACTIVE: LABELS.statusActive,
      BEING_CANCELLED: LABELS.statusBeingCancelled,
      CANCELLED: LABELS.statusCancelled
    }[zefixStatus] || zefixStatus
  );
}
