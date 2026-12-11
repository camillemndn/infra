_:

let
  quartoCache = ''
    location ~ /(site_libs|images)/ {
      expires 30d;
      add_header Cache-Control "public";
    }
    location ~ /figure-(html|revealjs)/ {
      expires 30d;
      add_header Cache-Control "public";
    }
  '';
in

{
  security.acme.certs."camillemondon.com".extraDomainNames = [ "www.camillemondon.com" ];

  services.nginx = {
    publicDomains = [
      "camillemondon.com"
      "camillemondon.fr"
    ];

    virtualHosts = {
      "camillemondon.com" = {
        root = "/srv/sites/camillemondon.com/www";

        extraConfig = ''
          rewrite ^([^.]*[^/])$ $1/ permanent;
          error_page 404 /404.html;
        '';

        locations = {
          "/assets/".extraConfig = ''
            expires 1y;
            add_header Cache-Control "public";
          '';

          "/dda/" = {
            alias = "/srv/sites/dda/www/";
            extraConfig = quartoCache;
          };

          "/education/ot/" = {
            alias = "/srv/sites/optimal-transport/www/";
            extraConfig = quartoCache;
          };

          "/education/icscoda/" = {
            alias = "/srv/sites/icscoda/www/";
            extraConfig = quartoCache;
          };

          "/education/plnar/" = {
            alias = "/srv/sites/plnar/www/";
            extraConfig = quartoCache;
          };

          "/projects/ot/".extraConfig = ''
            if ($request_uri ~ ^/projects/ot/(?<rest>.*)$) { return 301 /education/ot/$rest; }
          '';

          "/projects/icscoda/".extraConfig = ''
            if ($request_uri ~ ^/projects/icscoda/(?<rest>.*)$) { return 301 /education/icscoda/$rest; }
          '';

          "/projects/plnar/".extraConfig = ''
            if ($request_uri ~ ^/projects/plnar/(?<rest>.*)$) { return 301 /education/plnar/$rest; }
          '';

          "/thesis/" = {
            alias = "/srv/sites/thesis/www/";
            extraConfig = quartoCache;
          };

          "/publications/2026/icscomplex/" = {
            alias = "/srv/sites/icscomplex/www/";
            extraConfig = quartoCache;
          };

          "/publications/2026/danova/" = {
            alias = "/srv/sites/danova/www/";
            extraConfig = quartoCache;
          };

          "/publications/2026/icsfobi/" = {
            alias = "/srv/sites/icsfobi/www/";
            extraConfig = quartoCache;
            basicAuthFile = "/srv/sites/icsfobi_auth";
          };

          "/talks/fosdem24-clevis/" = {
            alias = "/srv/sites/fosdem24-clevis/www/";
            extraConfig = quartoCache;
          };

          "/talks/fda/".extraConfig = ''
            if ($request_uri ~ ^/talks/fda/(?<rest>.*)$) { return 301 /teaching/fda/$rest; }
          '';

          "/talks/jds2024/" = {
            alias = "/srv/sites/icscomplex/www/slides/jds2024/";
            extraConfig = quartoCache;
          };

          "/talks/codawork2024/" = {
            alias = "/srv/sites/icscomplex/www/slides/codawork2024/";
            extraConfig = quartoCache;
          };

          "/talks/helsinki2025/" = {
            alias = "/srv/sites/icscomplex/www/slides/helsinki2025/";
            extraConfig = quartoCache;
          };

          "/talks/helsinki2026/" = {
            alias = "/srv/sites/icsfobi/www/slides/";
            extraConfig = quartoCache;
          };

          "/talks/tse2025/" = {
            alias = "/srv/sites/icscomplex/www/slides/tse2025/";
            extraConfig = quartoCache;
          };

          "/teaching/hidimdaml".extraConfig = ''
            rewrite ^/teaching/hidimdaml/(.*)$ https://hidimdaml.camillemondon.com/$1 permanent;
          '';

          "/teaching/fda/" = {
            alias = "/srv/sites/thesis/www/slides/fda/";
            extraConfig = quartoCache;
          };

          "/teaching/ics/" = {
            alias = "/srv/sites/thesis/www/slides/ics/";
            extraConfig = quartoCache;
          };
        };
      };

      "www.camillemondon.com".locations."/".return = "301 https://camillemondon.com$request_uri";
      "camillemondon.fr".locations."/".return = "301 https://camillemondon.com$request_uri";

      "hidimdaml.camillemondon.com" = {
        extraConfig = ''
          error_page 404 https://camillemondon.com/404.html;
        ''
        + quartoCache;
        root = "/srv/sites/hidimdaml/www";
        locations."~ solution\\.(html|pdf)".basicAuthFile = "/srv/sites/camillemondon.com_auth";
      };
    };
  };
}
