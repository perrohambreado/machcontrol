// ESLint (flat config) para las Cloud Functions.
const js = require("@eslint/js");

module.exports = [
  js.configs.recommended,
  {
    languageOptions: {
      ecmaVersion: "latest",
      sourceType: "commonjs",
      globals: {
        console: true,
        process: true,
        require: true,
        module: true,
        exports: true,
      },
    },
    rules: {
      "max-len": ["warn", {code: 100}],
      "quote-props": ["warn", "consistent-as-needed"],
      "comma-dangle": ["warn", "always-multiline"],
      "eol-last": ["error", "always"],
    },
  },
];
