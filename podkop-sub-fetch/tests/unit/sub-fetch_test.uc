import { describe, it, mock, assert } from 'utest';
import * as subFetch from 'sub-fetch';
import * as fs from "fs";

const DOCKER_TEST_PATH = '/app/tests/unit';
const testResponse = fs.readfile(DOCKER_TEST_PATH + '/test-response.txt');
const expected = join("\n", map(split(testResponse, "\n"), (l)=>split(l, " ")[0]));

describe('podkop-sub-fetch', () => {
    it('decodes base64 and extracts valid links', () => {
        // 1. Mock fs.popen to return a Base64 encoded string instead of calling curl
        const m_fs = mock.global.patch('fs', {
            behavior: {
                popen: (cmd, mode) => {
                    assert.match(true, !!(match(cmd, /curl/))); // Verify curl was called
                    return {
                        read: (what) => b64enc(testResponse),
                        close: () => {}
                    };
                }
            }
        });

        // 2. Mock uci.cursor to capture what gets written
        let written_links = [];
        const m_uci = mock.global.patch('uci', {
            behavior: {
                cursor: () => ({
                    get: (pkg, sec, opt) => (opt == "enabled" ? "1" : "http://fake.url"),
                    set: (pkg, sec, opt, val) => { written_links = val; },
                    commit: (pkg) => true,
                    load: (pkg) => {},
                    foreach: (pkg, type, cb) => {}
                })
            }
        });

        // 3. Run the function
        subFetch.process_section(m_uci.cursor(), "test_section");

        // 4. Assertions
        assert.match(5, length(written_links));
        assert.match(expected, join("\n", written_links));

        // 5. Cleanup mocks
        mock.global.unpatch('fs');
        mock.global.unpatch('uci');
    });

    it('decodes raw and extracts valid links', () => {
        // 1. Mock fs.popen to return a Base64 encoded string instead of calling curl
        const m_fs = mock.global.patch('fs', {
            behavior: {
                popen: (cmd, mode) => {
                    assert.match(true, !!(match(cmd, /curl/))); // Verify curl was called
                    return {
                        read: (what) => testResponse,
                        close: () => {}
                    };
                }
            }
        });

        // 2. Mock uci.cursor to capture what gets written
        let written_links = [];
        const m_uci = mock.global.patch('uci', {
            behavior: {
                cursor: () => ({
                    get: (pkg, sec, opt) => (opt == "enabled" ? "1" : "http://fake.url"),
                    set: (pkg, sec, opt, val) => { written_links = val; },
                    commit: (pkg) => true,
                    load: (pkg) => {},
                    foreach: (pkg, type, cb) => {}
                })
            }
        });

        // 3. Run the function
        subFetch.process_section(m_uci.cursor(), "test_section");

        // 4. Assertions
        assert.match(5, length(written_links));
        assert.match(expected, join("\n", written_links));

        // 5. Cleanup mocks
        mock.global.unpatch('fs');
        mock.global.unpatch('uci');
    });
});