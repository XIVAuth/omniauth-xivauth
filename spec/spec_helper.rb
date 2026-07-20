require 'simplecov'

if ENV['CI']
  require 'simplecov-cobertura'
  SimpleCov.formatter = SimpleCov::Formatter::CoberturaFormatter
end

SimpleCov.coverage_dir 'tmp/testresults/coverage'

SimpleCov.start do
  skip '/spec/'
end

require 'omniauth'
require 'omniauth-xivauth'
require 'rspec'
require 'webmock/rspec'

WebMock.disable_net_connect!(allow_localhost: true)

def fixture(name)
  JSON.parse(File.read(File.join(__dir__, 'fixtures', name)))
end

RSpec.configure do |config|
  config.extend OmniAuth::Test::StrategyMacros, type: :strategy if defined?(OmniAuth::Test::StrategyMacros)
  
  if ENV['SOFT_FAIL_TESTS']
    config.failure_exit_code = 0
    config.error_exit_code = 1
  end
end
