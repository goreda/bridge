/* test double: the shape in2's return found - an or drops the download reason while the layout warning stands */
const layoutProblem = unreadable ? 'Mailing layout could not be read. Automatic saving is paused.' : '';
const downloadProblem = downloadFailed ? 'the download failed' : '';
const problem = layoutProblem || downloadProblem;
const statusLine = problem && jsxRuntimeExports.jsx('p', { className: 'admin-note', role: 'status', children: problem });
