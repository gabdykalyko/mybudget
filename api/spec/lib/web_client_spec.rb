# frozen_string_literal: true

require "rails_helper"
require "tmpdir"
require Rails.root.join("lib/middleware/web_client")

RSpec.describe WebClient do
  let(:root) { Dir.mktmpdir }
  let(:seen) { [] }
  let(:inner) do
    lambda do |env|
      seen << env["PATH_INFO"]
      [ 200, { "content-type" => "application/javascript" }, [ "1" ] ]
    end
  end
  let(:app) { described_class.new(inner, root: root) }

  before do
    FileUtils.mkdir_p(File.join(root, "app/_expo/static/js/web"))
    File.write(File.join(root, "app/index.html"), "<!doctype html><title>Budget</title>")
    File.write(File.join(root, "app/_expo/static/js/web/entry-abc123.js"), "1")
    File.write(File.join(root, "app/metadata.json"), "{}")
  end

  after { FileUtils.remove_entry(root) }

  def get(path, method: "GET")
    app.call(Rack::MockRequest.env_for(path, method: method))
  end

  it "is installed only when the image put the web build in public/app" do
    expect(described_class.installable?(root)).to be true
    FileUtils.rm(File.join(root, "app/index.html"))
    expect(described_class.installable?(root)).to be false
  end

  it "answers the app's routes with its index.html, never cached" do
    %w[/app /app/ /app/index.html /app/transactions /app/transaction/new].each do |path|
      status, headers, body = get(path)
      expect(status).to eq(200), path
      expect(headers["cache-control"]).to eq("no-cache")
      expect(headers["content-type"]).to start_with("text/html")
      expect(body.join).to include("<title>Budget</title>")
    end
    expect(seen).to be_empty
  end

  it "leaves the hashed bundles to the static server and caches them for a year" do
    status, headers, = get("/app/_expo/static/js/web/entry-abc123.js")
    expect(status).to eq(200)
    expect(headers["cache-control"]).to eq(WebClient::CACHE_FOREVER)
    expect(seen).to eq([ "/app/_expo/static/js/web/entry-abc123.js" ])
  end

  it "does not cache forever a file whose name has no hash" do
    _, headers, = get("/app/metadata.json")
    expect(headers["cache-control"]).to be_nil
  end

  it "does not step outside public/app" do
    status, _, body = get("/app/../config/master.key")
    expect(status).to eq(200)
    expect(body.join).to include("<title>Budget</title>")
  end

  it "passes everything outside /app, and anything but a page request, to Rails" do
    get("/api/v1/user")
    get("/")
    get("/apple")
    get("/app/transactions", method: "POST")
    expect(seen).to eq([ "/api/v1/user", "/", "/apple", "/app/transactions" ])
  end
end
