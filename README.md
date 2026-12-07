# Inboxroad SDK for Ruby

Requires Ruby 2.6 or newer. From this checkout run `gem build inboxroad.gemspec` and `gem install ./inboxroad-0.1.0.gem`. Set `INBOXROAD_API_KEY` in your environment and use a verified sending address.

```ruby
require 'inboxroad'
client = Inboxroad::Client.new
result = client.send_message(
  from_email: 'sender@example.com',
  to_email: 'recipient@example.com',
  subject: 'Hello from Inboxroad',
  text: 'Your first email from Ruby.'
)
puts result.fetch('message_id')
```

The client also supports bounces, complaints, contact lists, contacts and template lookup. API errors expose `status`, `body` and `retry_after`. Failed sends are not retried automatically.

Run `ruby client_test.rb` for offline tests. See the [API documentation](https://webapi.inboxroad.com/overview/) for fields and filters.
