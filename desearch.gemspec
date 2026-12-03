# frozen_string_literal: true

require_relative "lib/desearch/version"

Gem::Specification.new do |spec|
  spec.name = "desearch"
  spec.version = Desearch::VERSION
  spec.authors = ["Desearch"]
  spec.email = ["support@desearch.ai"]
  spec.summary = "Ruby client for the Desearch Search API"
  spec.description = "Run web searches and read structured results from the Desearch Search API."
  spec.homepage = "https://www.desearch.ai/"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"
  spec.require_paths = ["lib"]
  spec.files = [
    "CHANGELOG.md",
    "LICENSE",
    "README.md",
    "lib/desearch.rb",
    "lib/desearch/version.rb"
  ]
  spec.metadata = {
    "source_code_uri" => "https://github.com/Desearch-ai/desearch-ruby",
    "documentation_uri" => "https://www.desearch.ai/docs/guide/apis/search-api"
  }
end
