require 'json'
require 'net/http'
require 'uri'

module Inboxroad
  class ApiError < StandardError
    attr_reader :status, :body, :retry_after

    def initialize(status, body, retry_after)
      super("Inboxroad API returned HTTP #{status}")
      @status = status
      @body = body
      @retry_after = retry_after
    end
  end

  class Client
    def initialize(api_key: ENV['INBOXROAD_API_KEY'], base_url: 'https://webapi.inboxroad.com', timeout: 30, transport: nil)
      raise ArgumentError, 'An Inboxroad API key is required.' if api_key.to_s.strip.empty?

      @api_key = api_key
      @base_url = base_url
      @timeout = timeout
      @transport = transport || method(:perform)
    end

    def send_message(message)
      request(Net::HTTP::Post, '/api/v1/messages', body: message)
    end

    def bounces(query = {})
      request(Net::HTTP::Get, '/api/v1/bounces', query: query)
    end

    def complaints(query = {})
      request(Net::HTTP::Get, '/api/v1/fbl', query: query)
    end

    def contact_lists(query = {})
      request(Net::HTTP::Get, '/api/v2/contacts-lists/', query: query)
    end

    def contact_list(id)
      request(Net::HTTP::Get, list_path(id))
    end

    def create_contact_list(list)
      request(Net::HTTP::Post, '/api/v2/contacts-lists/', body: list)
    end

    def contacts(list_id, query = {})
      request(Net::HTTP::Get, list_path(list_id) + 'contacts/', query: query)
    end

    def create_contact(list_id, contact)
      request(Net::HTTP::Post, list_path(list_id) + 'contacts/', body: contact)
    end

    def email_templates(query = {})
      request(Net::HTTP::Get, '/api/v2/email-templates/', query: query)
    end

    def email_template_usage(id)
      request(Net::HTTP::Get, "/api/v2/email-templates/#{encode(id)}/usage/")
    end

    private

    def list_path(id)
      "/api/v2/contacts-lists/#{encode(id)}/"
    end

    def encode(id)
      URI.encode_www_form_component(id.to_s).gsub('+', '%20')
    end

    def request(method, path, query: {}, body: nil)
      uri = URI.join(@base_url, path)
      pairs = query.reject { |_, value| value.nil? }
      uri.query = URI.encode_www_form(pairs) unless pairs.empty?
      req = method.new(uri)
      req['X-API-Key'] = @api_key
      req['Accept'] = 'application/json'
      unless body.nil?
        req['Content-Type'] = 'application/json'
        req.body = JSON.generate(body)
      end

      response = @transport.call(uri, req)
      status = response.code.to_i
      success = (200..299).cover?(status)
      text = response.body.to_s
      begin
        data = text.empty? ? nil : JSON.parse(text)
      rescue JSON::ParserError
        raise if success

        data = text
      end
      raise ApiError.new(status, data, response['Retry-After']) unless success

      data
    end

    def perform(uri, request)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == 'https'
      http.open_timeout = @timeout
      http.read_timeout = @timeout
      http.max_retries = 0
      http.start { |session| session.request(request) }
    end
  end
end
