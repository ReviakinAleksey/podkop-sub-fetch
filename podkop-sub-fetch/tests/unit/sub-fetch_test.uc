import {assert, describe, it, mock} from 'utest';
import * as subFetch from 'sub-fetch';
import * as fs from "fs";

const DOCKER_TEST_PATH = '/app/tests/unit';
const testResponse = fs.readfile( DOCKER_TEST_PATH + '/test-response.txt' );
const expectedArray = map( split( testResponse, "\n" ), ( l ) => split( l, " " )[0] );
const expected = join( "\n", expectedArray );

function mockFsPlainCurlResponse()
{
    return mock.global.patch( 'fs', {
        behavior: {
            popen: ( cmd, mode ) => {
                assert.match( true, !!(match( cmd, /curl/ )) ); // Verify curl was called
                return {
                    read: ( what ) => testResponse,
                    close: () => {
                    }
                };
            }
        }
    } );
}

describe( 'podkop-sub-fetch', () => {
    it( 'decodes base64 and extracts valid links', () => {
        // 1. Mock fs.popen to return a Base64 encoded string instead of calling curl
        const m_fs = mock.global.patch( 'fs', {
            behavior: {
                popen: ( cmd, mode ) => {
                    assert.match( true, !!(match( cmd, /curl/ )) ); // Verify curl was called
                    return {
                        read: ( what ) => b64enc( testResponse ),
                        close: () => {
                        }
                    };
                }
            }
        } );

        // 2. Mock uci.cursor to capture what gets written
        let written_links = [];
        const m_uci = mock.global.patch( 'uci', {
            behavior: {
                cursor: () => ({
                    get: ( pkg, sec, opt ) => (opt == "enabled" ? "1" : "http://fake.url"),
                    set: ( pkg, sec, opt, val ) => {
                        written_links = val;
                    },
                    commit: ( pkg ) => true,
                    load: ( pkg ) => {
                    },
                    foreach: ( pkg, type, cb ) => {
                    }
                })
            }
        } );

        // 3. Run the function
        subFetch.process_section( m_uci.cursor(), "test_section" );

        // 4. Assertions
        assert.match( 5, length( written_links ) );
        assert.match( expected, join( "\n", written_links ) );

        // 5. Cleanup mocks
        mock.global.unpatch( 'fs' );
        mock.global.unpatch( 'uci' );
    } );

    it( 'decodes raw and extracts valid links', () => {
        mockFsPlainCurlResponse();

        // 2. Mock uci.cursor to capture what gets written
        let written_links = [];
        const m_uci = mock.global.patch( 'uci', {
            behavior: {
                cursor: () => ({
                    get: ( pkg, sec, opt ) => (opt == "enabled" ? "1" : "http://fake.url"),
                    set: ( pkg, sec, opt, val ) => {
                        written_links = val;
                    },
                    commit: ( pkg ) => true,
                    load: ( pkg ) => {
                    },
                    foreach: ( pkg, type, cb ) => {
                    }
                })
            }
        } );

        // 3. Run the function
        subFetch.process_section( m_uci.cursor(), "test_section" );

        // 4. Assertions
        assert.match( 5, length( written_links ) );
        assert.match( expected, join( "\n", written_links ) );

        // 5. Cleanup mocks
        mock.global.unpatch( 'fs' );
        mock.global.unpatch( 'uci' );
    } );

    it( 'limit option should trim links', () => {
        mockFsPlainCurlResponse();

        // 2. Mock uci.cursor to capture what gets written
        let written_links = [];
        const m_uci = mock.global.patch( 'uci', {
            behavior: {
                cursor: () => ({
                    get: ( pkg, sec, opt ) => {
                        if( opt == "enabled" )
                        {
                            return "1";
                        }
                        if( opt == "limit" )
                        {
                            return '3';
                        }
                        else
                        {
                            return "http://fake.url";
                        }
                    },
                    set: ( pkg, sec, opt, val ) => {
                        written_links = val;
                    },
                    commit: ( pkg ) => true,
                    load: ( pkg ) => {
                    },
                    foreach: ( pkg, type, cb ) => {
                    }
                })
            }
        } );

        // 3. Run the function
        subFetch.process_section( m_uci.cursor(), "test_section" );

        // 4. Assertions
        assert.match( 3, length( written_links ) );
        assert.match( join( "\n", [expectedArray[0], expectedArray[1], expectedArray[2]] ), join( "\n", written_links ) );

        // 5. Cleanup mocks
        mock.global.unpatch( 'fs' );
        mock.global.unpatch( 'uci' );
    } );

    it( 'filter out links by simple pattern', () => {
        mockFsPlainCurlResponse();

        // 2. Mock uci.cursor to capture what gets written
        let written_links = [];
        const m_uci = mock.global.patch( 'uci', {
            behavior: {
                cursor: () => ({
                    get: ( pkg, sec, opt ) => {
                        if( opt == "enabled" )
                        {
                            return "1";
                        }
                        if( opt == "filter_out" )
                        {
                            return ['type=xhttp'];
                        }
                        else
                        {
                            return "http://fake.url";
                        }
                    },
                    set: ( pkg, sec, opt, val ) => {
                        written_links = val;
                    },
                    commit: ( pkg ) => true,
                    load: ( pkg ) => {
                    },
                    foreach: ( pkg, type, cb ) => {
                    }
                })
            }
        } );

        // 3. Run the function
        subFetch.process_section( m_uci.cursor(), "test_section" );

        // 4. Assertions
        assert.match( 4, length( written_links ) );
        assert.match( join( "\n", [expectedArray[0], expectedArray[1], expectedArray[2], expectedArray[4]] ), join( "\n", written_links ) );

        // 5. Cleanup mocks
        mock.global.unpatch( 'fs' );
        mock.global.unpatch( 'uci' );
    } );

    it( 'filter out links by regex pattern', () => {
        mockFsPlainCurlResponse();

        // 2. Mock uci.cursor to capture what gets written
        let written_links = [];
        const m_uci = mock.global.patch( 'uci', {
            behavior: {
                cursor: () => ({
                    get: ( pkg, sec, opt ) => {
                        if( opt == "enabled" )
                        {
                            return "1";
                        }
                        if( opt == "filter_out" )
                        {
                            return ['type=.http'];
                        }
                        else
                        {
                            return "http://fake.url";
                        }
                    },
                    set: ( pkg, sec, opt, val ) => {
                        written_links = val;
                    },
                    commit: ( pkg ) => true,
                    load: ( pkg ) => {
                    },
                    foreach: ( pkg, type, cb ) => {
                    }
                })
            }
        } );

        // 3. Run the function
        subFetch.process_section( m_uci.cursor(), "test_section" );

        // 4. Assertions
        assert.match( 3, length( written_links ) );
        assert.match( join( "\n", [expectedArray[0], expectedArray[1], expectedArray[2]] ), join( "\n", written_links ) );

        // 5. Cleanup mocks
        mock.global.unpatch( 'fs' );
        mock.global.unpatch( 'uci' );
    } );

    it( 'filter out links by multiple filters', () => {
        mockFsPlainCurlResponse();

        // 2. Mock uci.cursor to capture what gets written
        let written_links = [];
        const m_uci = mock.global.patch( 'uci', {
            behavior: {
                cursor: () => ({
                    get: ( pkg, sec, opt ) => {
                        if( opt == "enabled" )
                        {
                            return "1";
                        }
                        if( opt == "filter_out" )
                        {
                            return ['type=.http', 'type=grpc'];
                        }
                        else
                        {
                            return "http://fake.url";
                        }
                    },
                    set: ( pkg, sec, opt, val ) => {
                        written_links = val;
                    },
                    commit: ( pkg ) => true,
                    load: ( pkg ) => {
                    },
                    foreach: ( pkg, type, cb ) => {
                    }
                })
            }
        } );

        // 3. Run the function
        subFetch.process_section( m_uci.cursor(), "test_section" );

        // 4. Assertions
        assert.match( 2, length( written_links ) );
        assert.match( join( "\n", [expectedArray[0], expectedArray[1]] ), join( "\n", written_links ) );

        // 5. Cleanup mocks
        mock.global.unpatch( 'fs' );
        mock.global.unpatch( 'uci' );
    } );
} );