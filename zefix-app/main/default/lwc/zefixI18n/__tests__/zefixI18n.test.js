import {
  LABELS,
  format,
  statusLabel,
  zefixLanguage,
  zefixLink
} from "c/zefixI18n";

describe("c-zefix-i18n", () => {
  it("fills placeholders like String.format", () => {
    expect(format("{0} hits", 3)).toBe("3 hits");
    expect(format("HTTP {0} {1}: {2}", 401, "Unauthorized", "")).toBe(
      "HTTP 401 Unauthorized: "
    );
    expect(format("UID {0} / {0}", "CHE1")).toBe("UID CHE1 / CHE1");
  });

  it("keeps placeholders without a value and tolerates empty templates", () => {
    expect(format("{0} and {1}", "a")).toBe("a and {1}");
    expect(format(undefined, "a")).toBe("");
    expect(format(null)).toBe("");
  });

  it("maps the user's language to a zefix.ch language", () => {
    expect(zefixLanguage("de")).toBe("de");
    expect(zefixLanguage("fr")).toBe("fr");
    expect(zefixLanguage("it")).toBe("it");
    expect(zefixLanguage("en-US")).toBe("en");
    expect(zefixLanguage("en_GB")).toBe("en");
    expect(zefixLanguage("es")).toBe("de");
    expect(zefixLanguage("")).toBe("de");
  });

  it("falls back to a UID search link without an EHRAID", () => {
    expect(zefixLink("", "it", "CHE-107.721.785")).toBe(
      "https://www.zefix.ch/it/search/entity/list?name=CHE107721785&directLink=true"
    );
    expect(zefixLink("1", "it", "CHE-107.721.785")).toBe(
      "https://www.zefix.ch/it/search/entity/list/firm/1"
    );
  });

  it("builds the zefix.ch link only with an EHRAID or UID", () => {
    expect(zefixLink("276064", "fr")).toBe(
      "https://www.zefix.ch/fr/search/entity/list/firm/276064"
    );
    expect(zefixLink("", "de")).toBe("");
    expect(zefixLink(null, "de")).toBe("");
  });

  it("translates known statuses and passes unknown ones through", () => {
    expect(statusLabel("ACTIVE")).toBe(LABELS.statusActive);
    expect(statusLabel("BEING_CANCELLED")).toBe(LABELS.statusBeingCancelled);
    expect(statusLabel("CANCELLED")).toBe(LABELS.statusCancelled);
    expect(statusLabel("SOMETHING_NEW")).toBe("SOMETHING_NEW");
  });

  it("resolves every label", () => {
    Object.entries(LABELS).forEach(([key, value]) => {
      expect(typeof value).toBe("string");
      expect(value).not.toBe("");
      expect(key).not.toBe("");
    });
  });
});
