'use strict';

// Loads a QML ".pragma library" JavaScript file into an isolated vm context
// so it can be unit-tested with plain Node.
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

// `imports` maps the alias of a ".import "x.js" as Alias" line to the project
// path of that file, so a module that uses another one can be loaded too.
module.exports = function loadQmlJs(relativePath, imports) {
    const sourcePath = path.join(__dirname, '../..', relativePath);
    const source = fs
        .readFileSync(sourcePath, 'utf8')
        .replace(/^\s*\.(?:pragma|import)\b.*$/gm, '');

    const context = {};
    for (const [alias, file] of Object.entries(imports || {}))
        context[alias] = loadQmlJs(file);
    vm.createContext(context);
    vm.runInContext(source, context, { filename: sourcePath });
    return context;
};
