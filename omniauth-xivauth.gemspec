$LOAD_PATH.push File.expand_path('lib', __dir__)
require 'omniauth/xivauth/version'

Gem::Specification.new do |spec|
  spec.name          = 'omniauth-xivauth'
  spec.version       = Omniauth::Xivauth::VERSION
  spec.authors       = ['Kaz Wolfe', 'XIVAuth Development Team']
  spec.email         = %w[hi@wolf.dev support@xivauth.net]

  spec.summary       = 'XIVAuth strategy for OmniAuth'
  spec.description   = 'An OmniAuth strategy to authenticate users against XIVAuth, a third-party authentication ' \
                       'service for Final Fantasy XIV.'
  spec.homepage      = 'https://github.com/xivauth/omniauth-xivauth'
  spec.license       = 'MIT'
  spec.metadata      = {
    'source_code_uri' => 'https://github.com/xivauth/omniauth-xivauth.git',
    'changelog_uri' => 'https://github.com/xivauth/omniauth-xivauth/blob/main/CHANGELOG.md',
    'github_repo' => 'ssh://github.com/xivauth/omniauth-xivauth',
    'rubygems_mfa_required' => 'true',
  }
  spec.required_ruby_version = '>= 3.3'

  spec.files         = `git ls-files -z`.split("\x0").reject { |f| f.match(%r{^(spec)/}) }
  spec.executables   = spec.files.grep(%r{^bin/}) { |f| File.basename(f) }
  spec.require_paths = ['lib']

  spec.add_dependency 'omniauth', '~> 2.0'
  spec.add_dependency 'omniauth-oauth2', '~> 1.8'
end
