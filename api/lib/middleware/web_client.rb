# frozen_string_literal: true

# Serves the Expo app's web build under /app from this process, so one origin
# answers https://budget.hokage.dev for the API, the pages and the app, and the
# app signs in with the session cookie (docs/decisions.md, "ADR 0001 applies"
# and "The app's web build under /app").
#
# The build is public/app (`web.output: "single"`, `experiments.baseUrl:
# "/app"` in mobile/app.json):
#
# - /app, /app/ and any /app/... that is not a file is a route of the app
#   (/app/transactions, /app/categories): public/app/index.html, never cached,
#   since every deploy points it at new bundles.
# - A file there goes to the static server. The bundles and assets carry a
#   hash in their names, so they are cached for a year.
# - Everything else is Rails as before (the API, /up, web/'s pages at /).
#
# Only installed when the image put the web build in public/app
# (config/application.rb).
class WebClient
  PREFIX = "/app"
  IMMUTABLE = %r{\A/app/(_expo/static|assets)/}
  CACHE_FOREVER = "public, max-age=31536000, immutable"

  def self.installable?(root)
    File.file?(File.join(root.to_s, "app", "index.html"))
  end

  def initialize(app, root:)
    @app = app
    @root = root.to_s
    @index = File.join(@root, "app", "index.html")
  end

  def call(env)
    path = env["PATH_INFO"].to_s
    return @app.call(env) unless under_app?(path) && %w[GET HEAD].include?(env["REQUEST_METHOD"])
    return index if app_route?(path)

    status, headers, body = @app.call(env)
    headers["cache-control"] = CACHE_FOREVER if status == 200 && IMMUTABLE.match?(path)
    [ status, headers, body ]
  end

  private

  def under_app?(path)
    path == PREFIX || path.start_with?("#{PREFIX}/")
  end

  def app_route?(path)
    rest = path.delete_prefix(PREFIX)
    rest.empty? || rest == "/" || rest == "/index.html" || !public_file?(path)
  end

  def public_file?(path)
    return false if path.include?("..")

    File.file?(File.join(@root, path))
  end

  def index
    body = File.binread(@index)
    headers = {
      "content-type" => "text/html; charset=utf-8",
      "content-length" => body.bytesize.to_s,
      "cache-control" => "no-cache"
    }
    [ 200, headers, [ body ] ]
  end
end
