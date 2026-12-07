const { jestConfig } = require("@salesforce/sfdx-lwc-jest/config");

module.exports = {
  ...jestConfig,
  modulePathIgnorePatterns: ["<rootDir>/.localdevserver"],
  moduleNameMapper: {
    ...jestConfig.moduleNameMapper,
    "^lightning/flowSupport$":
      "<rootDir>/zefix-app/test/jest-mocks/lightning/flowSupport"
  }
};
