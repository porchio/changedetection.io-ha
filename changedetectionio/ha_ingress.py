"""
Home Assistant add-on Ingress support.

Home Assistant serves an add-on's web UI under a per-install sub path such as /api/hassio_ingress/<token>/, through its
Supervisor's ingress proxy, and tells the add-on that path in the X-Ingress-Path header. changedetection.io already
supports a sub path through X-Forwarded-Prefix (USE_X_SETTINGS), so this middleware copies one into the other.

  HA_INGRESS          set (by docker-entrypoint.sh when run as an add-on) to enable this middleware
  HA_INGRESS_PROXY    IP of the ingress proxy, default 172.30.32.2 (fixed by the Supervisor)

Only requests whose TCP peer is the ingress proxy are touched, so a client reaching the optional direct port cannot
choose its own prefix. Must wrap OUTSIDE ProxyFix and restrict_proxy_fix_trust, so they see the prefix.
"""
import os

DEFAULT_INGRESS_PROXY = '172.30.32.2'


def ingress_prefix_middleware(wsgi_app, ingress_proxy=None):
    proxy = ingress_proxy or os.getenv('HA_INGRESS_PROXY', DEFAULT_INGRESS_PROXY).strip()

    def middleware(environ, start_response):
        path = environ.get('HTTP_X_INGRESS_PATH', '')
        if environ.get('REMOTE_ADDR') == proxy and path:
            environ['HTTP_X_FORWARDED_PREFIX'] = path.rstrip('/')
        return wsgi_app(environ, start_response)

    return middleware
