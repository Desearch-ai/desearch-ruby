# frozen_string_literal: true

require "json"
require "net/http"
require "openssl"
require_relative "desearch/version"

module Desearch
  class Error < StandardError; end
  class NetworkError < Error; end
  class ResponseError < Error; end

  class HTTPError < Error
    attr_reader :status

    def initialize(status)
      @status = status
      super("Desearch Search returned HTTP #{status}.")
    end
  end

  class Client
    ENDPOINT = URI("https://api.desearch.ai/search").freeze
    private_constant :ENDPOINT

    def initialize(api_key: ENV["DESEARCH_API_KEY"])
      unless api_key.is_a?(String) && api_key.ascii_only? && /\A[!-~]+\z/.match?(api_key)
        raise ArgumentError, "Set DESEARCH_API_KEY or pass a valid API key."
      end

      @api_key = api_key.dup.freeze
    end

    def inspect
      "#<#{self.class}>"
    end

    def pretty_print(printer)
      printer.text(inspect)
    end

    def search(query, mode: nil, count: nil, start_date: nil, end_date: nil, highlights: nil,
               page_text: nil, summary: nil, include_domains: nil, exclude_domains: nil)
      unless query.is_a?(String) && query.valid_encoding? && query.length.between?(1, 2000)
        raise ArgumentError, "Search query must be a string between 1 and 2,000 characters."
      end

      request = Net::HTTP::Post.new(ENDPOINT)
      request["Authorization"] = @api_key
      request["Content-Type"] = "application/json"
      request["Accept"] = "application/json"
      request.body = encode(query: query, mode: mode, count: count, start_date: start_date,
                            end_date: end_date, highlights: highlights, page_text: page_text,
                            summary: summary, include_domains: include_domains,
                            exclude_domains: exclude_domains)

      response = send_request(request)
      status = response.code.to_i
      raise HTTPError.new(status), cause: nil unless status == 200

      parse(response.body)
    end

    private

    def encode(options)
      JSON.generate(options.compact)
    rescue JSON::GeneratorError
      raise ArgumentError, "Search parameters must be valid JSON values.", cause: nil
    end

    def send_request(request)
      http = Net::HTTP.new(ENDPOINT.host, ENDPOINT.port, nil)
      http.use_ssl = true
      http.verify_mode = OpenSSL::SSL::VERIFY_PEER
      http.open_timeout = 5
      http.read_timeout = 30
      http.write_timeout = 10
      http.max_retries = 0
      http.start { |connection| connection.request(request) }
    rescue SocketError, SystemCallError, IOError, Timeout::Error, OpenSSL::SSL::SSLError,
           Net::ProtocolError, Net::HTTPBadResponse, Net::HTTPHeaderSyntaxError
      raise NetworkError, "Could not complete the Desearch Search request.", cause: nil
    end

    def parse(body)
      payload = JSON.parse(body.to_s)
      results = payload["results"] if payload.is_a?(Hash)
      unless results.is_a?(Array) && results.all? { |result| valid_result?(result) }
        raise ResponseError, "Desearch Search returned an invalid result list."
      end

      payload
    rescue JSON::ParserError
      raise ResponseError, "Desearch Search returned invalid JSON.", cause: nil
    end

    def valid_result?(result)
      result.is_a?(Hash) && result["url"].is_a?(String) && result["title"].is_a?(String)
    end
  end
end
