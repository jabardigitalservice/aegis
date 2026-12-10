// Fake build: the env from the calling step must reach this script and go into the build output.
const fs = require('fs');
const isNumber = require('is-number');

if (!process.env.APP_MESSAGE || !isNumber(1)) process.exit(1);
fs.mkdirSync('dist', { recursive: true });
fs.writeFileSync('dist/index.html', `<p>${process.env.APP_MESSAGE}</p>\n`);
