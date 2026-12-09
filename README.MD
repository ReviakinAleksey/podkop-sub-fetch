# podkop-sub-fetch

OpenWrt package that fetches proxy subscription URLs, parses them, and updates the `urltest_proxy_links` list in the main `podkop` service UCI configuration.

## Preconditions

OpenWrt 25.12 router with `podkop` installed.
Podkop should have configured `URLTest` section (section name: MyProvider in following examples).

## Configuration

### Via config file

Edit `/etc/config/podkop-sub-fetch` to add your subscriptions:

```text
config subscription 'MyProvider'
    option enabled '1'
    option subscription_url 'https://your-subscription-url.com/link'
```

### Via Command line

1. View Current Configuration
   To see your current subscriptions and their settings:
    ```shell
    uci show podkop-sub-fetch
    ```
    2. Add a New Subscription
       To add a completely new subscription with a custom name (e.g., MyProvider):
        ```shell
        # Create the new named section of type 'subscription'
        uci set podkop-sub-fetch.MyProvider=subscription
     
        # Set the required options
        uci set podkop-sub-fetch.MyProvider.enabled='1'
        uci set podkop-sub-fetch.MyProvider.subscription_url='https://another-provider.com/sub_link'
        ```
3. Configure an Existing Section (e.g., SomeVPN)
   If you want to update the URL for the default SomeVPN section:
    ```shell
    uci set podkop-sub-fetch.SomeVPN.subscription_url='https://your-provider.com/subscription_link'
    uci set podkop-sub-fetch.SomeVPN.enabled='1'
    ```
4. Save (Commit) Changes
   UCI changes are kept in memory until you commit them to the actual configuration file (/etc/config/podkop-sub-fetch):
    ```shell
    uci commit podkop-sub-fetch
    ```

## Optional options:

### limit

Limit of links number passed to `podkop` section from subscription url

```text
config subscription 'MyProvider'
    option enabled '1'
    option subscription_url 'https://your-subscription-url.com/link'
    option limit '3'
```

### filter_out

Regexp pattern array to filter out links from subscription before passing to `podkop`
```text
config subscription 'MyProvider'
    option enabled '1'
    option subscription_url 'https://your-subscription-url.com/link'
    list filter_out 'type=xhttp'
    list filter_out 'type=.http'
```

## Usage

### Manual Execution

```shell
# Update all enabled subscriptions
/usr/bin/podkop-sub-fetch.uc

# Update a specific section only
/usr/bin/podkop-sub-fetch.uc SomeVPN
```

## Automatic Execution

Runs automatically via cron every 6 hours (configured in /etc/cron.d/podkop-sub-fetch).

## Technical Details

Source Config: /etc/config/podkop-sub-fetch (reads enabled and subscription_url)
Target Config: /etc/config/podkop (writes urltest_proxy_links list)
Supported Protocols: vless, hysteria2, vmess, trojan, ss
Features: Automatically detects and decodes Base64-encoded subscription payloads.
Dependencies: curl, ca-bundle, ucode (with fs, uci, and regexp modules).

### How to trigger build

```shell
git tag v1.0.0
git push origin v1.0.0
```

### How to install package on router

```shell
curl --output /tmp/podkop-fetch.ipk -L  "https://github.com/ReviakinAleksey/podkop-sub-fetch/releases/download/v1.0.9/podkop-sub-fetch-1.0.9-r1.apk"

apk add --allow-untrusted /tmp/podkop-fetch.ipk
```
