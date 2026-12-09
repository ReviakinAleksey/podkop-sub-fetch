import * as fs from "fs";
import * as uci from "uci";

// Separate namespaces for reading config and writing results
const SRC_CONFIG_NAME = "podkop-sub-fetch";
const DST_CONFIG_NAME = "podkop";

const SECTION_TYPE = "subscription";
const UCI_SECTION_ENABLED_OPTION = "enabled";
const UCI_SECTION_URL_OPTION = "subscription_url";
const UCI_SECTION_LIST_OPTION = "urltest_proxy_links";
const UCI_SECTION_LIMIT_OPTION = "limit";
const UCI_SECTION_FILTER_OUT_OPTION = "filter_out";

// Regex to match valid proxy protocols
const PROTO_RE = regexp( "^(vless|hysteria2|vmess|trojan|ss)://" );

function log( msg )
{
    system( ["logger", "-t", "podkop-sub-fetch", msg] );
}

function fetch_url( url )
{
    // Escape single quotes in URL to prevent shell injection'
    let safe_url = replace( url, "'", "'\\''" );
    let f = fs.popen( `curl -sL -A 'Clash' '${safe_url}'`, "r" );
    if( !f )
    {
        return null;
    }

    let data = f.read( "all" );
    f.close();
    return data;
}

function process_section( cursor, section_name )
{
    // Read configuration from the source namespace
    let enabled = cursor.get( SRC_CONFIG_NAME, section_name, UCI_SECTION_ENABLED_OPTION );
    if( enabled != "1" )
    {
        return;
    }

    let sub_url = cursor.get( SRC_CONFIG_NAME, section_name, UCI_SECTION_URL_OPTION );
    if( !sub_url )
    {
        log( `Section '${section_name}': skipped, '${UCI_SECTION_URL_OPTION}' not set` );
        return;
    }

    log( `Section '${section_name}': fetching from ${sub_url}` );
    let raw_data = fetch_url( sub_url );
    if( !raw_data || length( raw_data ) == 0 )
    {
        log( `Section '${section_name}': error, empty response` );
        return;
    }

    // Check and decode Base64 if necessary using standard ucode b64dec function
    if( index( raw_data, "://" ) == -1 )
    {
        let decoded = b64dec( raw_data );
        // b64dec yields null for undecodable input, making this check safe
        if( decoded && index( decoded, "://" ) != -1 )
        {
            raw_data = decoded;
            log( `Section '${section_name}': decoded from Base64` );
        }
    }

    // Extract valid protocol links
    let links = [];
    let lines = split( raw_data, "\n" );
    for( let line in lines )
    {
        line = trim( line );
        line = split( line, " " )[0];
        if( length( line ) > 0 && match( line, PROTO_RE ) )
        {
            push( links, line );
        }
    }

    if( length( links ) == 0 )
    {
        log( `Section '${section_name}': no valid links found` );
        return;
    }

    let filters = cursor.get( SRC_CONFIG_NAME, section_name, UCI_SECTION_FILTER_OUT_OPTION );
    if( type( filters ) === 'array' )
    {
        for( let pattern in filters )
                //match("HELLO", regexp("hello", "i")));
        {
            let filtered_links = filter( links, ( l ) => !match( l, regexp( pattern, "i" ) ) );
            let diff = length( links ) - length( filtered_links );
            if( diff !== 0 )
            {
                log( `Filtered out '${diff}' sections by pattern: ${pattern}` );
                links = filtered_links;
            }
        }
    }

    if( length( links ) == 0 )
    {
        log( `Section '${section_name}': all links filtered out` );
        return;
    }


    let limitStr = cursor.get( SRC_CONFIG_NAME, section_name, UCI_SECTION_LIMIT_OPTION );
    if( limitStr && int( limitStr ) > 1 && length( links ) > int( limitStr ) )
    {
        log( `Section '${section_name}': limit ${length( links )} received links to  ${limitStr}` );
        links = slice( links, 0, int( limitStr ) );
    }

    // Write results to the destination namespace (podkop service config)
    cursor.set( DST_CONFIG_NAME, section_name, UCI_SECTION_LIST_OPTION, links );
    if( !cursor.commit( DST_CONFIG_NAME ) )
    {
        log( `Section '${section_name}': failed to commit changes to ${DST_CONFIG_NAME}` );
        return;
    }

    log( `Section '${section_name}': successfully updated ${length( links )} links in ${DST_CONFIG_NAME}` );
}

function main( argv )
{
    let cursor = uci.cursor();
    cursor.load( "podkop-sub-fetch" );
    cursor.load( "podkop" );
    let target_section = argv[1];
    if( target_section )
    {
        process_section( cursor, target_section );
    }
    else
    {
        cursor.foreach( "podkop-sub-fetch", SECTION_TYPE, function ( s ) {
            process_section( cursor, s[".name"] );
        } );
    }
}

export {process_section, main};