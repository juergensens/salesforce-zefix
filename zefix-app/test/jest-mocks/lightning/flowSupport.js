/**
 * Jest mock for lightning/flowSupport.
 *
 * The stub shipped with sfdx-lwc-jest constructs the event without a detail, so a test cannot
 * see which attribute a component handed back to the flow - which is the whole contract of a
 * flow screen component. This mock keeps the detail the real event carries.
 */
export const FlowAttributeChangeEventName = "lightning__flowattributechange";
export const FlowNavigationNextEventName = "lightning__flownavigationnext";
export const FlowNavigationBackEventName = "lightning__flownavigationback";

export class FlowAttributeChangeEvent extends CustomEvent {
  constructor(attributeName, value) {
    super(FlowAttributeChangeEventName, {
      bubbles: true,
      composed: true,
      cancelable: false,
      detail: { attributeName, value }
    });
  }
}

export class FlowNavigationNextEvent extends CustomEvent {
  constructor() {
    super(FlowNavigationNextEventName, { bubbles: true, composed: true });
  }
}

export class FlowNavigationBackEvent extends CustomEvent {
  constructor() {
    super(FlowNavigationBackEventName, { bubbles: true, composed: true });
  }
}
