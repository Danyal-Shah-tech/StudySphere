module.exports = {
  env: {
    es6: true,
    node: true,
  },
  parserOptions: {
    ecmaVersion: 2018,
  },
  extends: [
    "eslint:recommended",
    "google",
  ],
  rules: {
    "no-restricted-globals": ["error", "name", "length"],
    "prefer-arrow-callback": "error",
    "quotes": ["error", "double", { allowTemplateLiterals: true }],
    "no-trailing-spaces": ["error"], // Added to fix trailing spaces
    "eol-last": ["error", "always"], // Added to ensure newline at end
    "indent": ["error", 2], // Ensure consistent 2-space indentation
    "max-len": ["error", { code: 120 }], // Relaxed max length
    "comma-dangle": ["error", "always-multiline"], // For consistent commas
    "object-curly-spacing": ["error", "always"], // For object spacing
    "no-unused-vars": ["error"], // For unused variables
  },
  overrides: [
    {
      files: ["**/*.spec.*"],
      env: {
        mocha: true,
      },
      rules: {},
    },
  ],
  globals: {},
};
