require 'minitest/autorun'
require_relative 'lib/inboxroad'

class InboxroadClientTest < Minitest::Test
  Response = Struct.new(:code, :body, :headers) do
    def [](name)
      headers[name]
    end
  end

  def test_sending_and_filters
    calls = []
    client = Inboxroad::Client.new(api_key: 'test', transport: lambda do |uri, request|
      calls << [uri, request]
      Response.new('200', '{"message_id":"example"}', {})
    end)
    assert_equal 'example', client.send_message(text: 'Hello')['message_id']
    client.email_templates(categories: %w[transactional newsletters])
    assert_equal '/api/v1/messages', calls[0][0].path
    assert_equal 'test', calls[0][1]['X-API-Key']
    assert_equal({ 'text' => 'Hello' }, JSON.parse(calls[0][1].body))
    assert_equal [['categories', 'transactional'], ['categories', 'newsletters']], URI.decode_www_form(calls[1][0].query)
  end

  def test_rate_limit_error
    client = Inboxroad::Client.new(api_key: 'test', transport: ->(*) { Response.new('429', '{}', { 'Retry-After' => '8' }) })
    error = assert_raises(Inboxroad::ApiError) { client.bounces }
    assert_equal 429, error.status
    assert_equal '8', error.retry_after
  end
end
