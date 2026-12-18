'use strict';

// Loads a QML ".pragma library" JavaScript file into an isolated vm context
// so it can be unit-tested with plain Node.
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

module.exports = function loadQmlJs(relativePath) {
    const sourcePath = path.join(__dirname, '../..', relativePath);
    const source = fs
        .readFileSync(sourcePath, 'utf8')
        .replace(/^\s*\.(?:pragma|import)\b.*$/gm, '');

    const context = {};
    vm.createContext(context);
    vm.runInContext(source, context, { filename: sourcePath });
    return context;
};
