# CloudFlare DDNS
Keeps my subdomain's `A` record on Cloudflare pointing at my current public IP.

Image: [favonia/cloudflare-ddns](https://github.com/favonia/cloudflare-ddns)

## Setup
Copy `.env.sample` to `.env` and set:
- `ENV_API_KEY`: a Cloudflare [API token](https://dash.cloudflare.com/profile/api-tokens)
  with the *Edit zone DNS* template, limited to your zone. The old global API key
  doesn't work.
- `ENV_ZONE` and `ENV_SUBDOMAIN`: the record to update, as
  `ENV_SUBDOMAIN.ENV_ZONE`. Wildcards such as `*.home` work.
- `ENV_PROXIED`: only applies when the record is first created.
