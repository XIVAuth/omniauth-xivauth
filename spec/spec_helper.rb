# frozen_string_literal: true

require 'simplecov'
SimpleCov.start do
  add_filter '/spec/'
end

require 'omniauth'
require 'omniauth-xivauth'
require 'rspec'
require 'rack/test'
require 'webmock/rspec'

WebMock.disable_net_connect!(allow_localhost: true)

def fixture(name)
  JSON.parse(File.read(File.join(__dir__, 'fixtures', name)))
end

RSpec.configure do |config|
  config.include Rack::Test::Methods
  config.extend OmniAuth::Test::StrategyMacros, type: :strategy if defined?(OmniAuth::Test::StrategyMacros)
end
