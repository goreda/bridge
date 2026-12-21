/* test double: the shape the card's fifth criterion requires - both reasons, layout first, neither dropped */
const layoutProblem = unreadable ? 'Mailing layout could not be read. Automatic saving is paused.' : '';
const downloadProblem = downloadFailed ? 'the download failed' : '';
const problem = [layoutProblem, downloadProblem].filter(Boolean).join(' ');
const statusLine = problem && jsxRuntimeExports.jsx('p', { className: 'admin-note', role: 'status', children: problem });
