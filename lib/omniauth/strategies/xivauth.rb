require 'omniauth-oauth2'

module OmniAuth
  module Strategies
    class Xivauth < OmniAuth::Strategies::OAuth2
      DEFAULT_SCOPE = "user".freeze
      LODESTONE_CHARACTER_URL = "https://na.finalfantasyxiv.com/lodestone/character/%s/".freeze

      option :name, "xivauth"

      option :client_options, {
        site: "https://xivauth.net/api/v1",
        authorize_url: "/oauth/authorize",
        token_url: "/oauth/token"
      }

      option :authorize_options, [ :scope ]

      # When the user scope is granted, character information is relegated to
      # optional. To reduce traffic, we don't fetch characters until they're
      # needed, or the developer requests eager loading.
      option :fetch_characters, false

      info do
        if user_data
          {
            name: user_data['display_name'],
            email: user_data['email_verified'] ? user_data['email'] : nil,
            picture: user_data['avatar_url'],
          }
        elsif primary_character
          {
            name: primary_character['name'],
            image: primary_character['portrait_url'],
            location: primary_character['home_world'],
            urls: {
              lodestone: format(LODESTONE_CHARACTER_URL, primary_character['lodestone_id'])
            },

            # Not officially part of OmniAuth spec, but important enough to justify its own field.
            lodestone_id: primary_character['lodestone_id'],
          }
        else
          {}
        end
      end

      uid do
        if user_data
          user_data['id']
        elsif primary_character
          primary_character['persistent_key']
        end
      end

      extra do
        {
          raw_info: user_data || primary_character,
          user: user_data,
          characters: character_data,
        }
      end

      # NOTE: assumes the token response echoes back the granted scope as a
      # space-delimited `scope` param, readable via `access_token.params`.
      def granted_scopes
        return @granted_scopes if defined?(@granted_scopes)

        scope = access_token.params && access_token.params['scope']
        @granted_scopes = scope.to_s.split(' ')
      end

      def user_scope_granted?
        granted_scopes.include?('user') || granted_scopes.include?('user:manage')
      end

      def character_scope_granted?
        granted_scopes.include?('character')
      end

      # Only fetched when the `user` scope was granted. The `user:email`
      # scope only adds fields to this same payload, it doesn't change
      # whether the request is made.
      def user_data
        return @user_data if defined?(@user_data)

        @user_data = user_scope_granted? ? access_token.get('user').parsed : nil
      end

      # Fetched when the `character` scope was granted, EXCEPT when `user`
      # is also granted, in which case it's only fetched if `fetch_characters`
      # is enabled (avoids an unwanted API call on every login). Always
      # fetched in the character-only flow since it's required for uid/info.
      def character_data
        return @character_data if defined?(@character_data)

        should_fetch = character_scope_granted? && (!user_scope_granted? || options.fetch_characters)
        @character_data = access_token.get('characters').parsed if should_fetch
      end

      # The single character returned when `character` scope is granted
      # without `user` scope (the character-only sign-in flow).
      def primary_character
        return nil if user_scope_granted? || !character_scope_granted?

        character_data&.first
      end

      def authorize_params
        super.tap do |params|
          options[:authorize_options].each do |option|
            params[option] = request.params[option.to_s] if request.params[option.to_s]
          end

          params[:scope] ||= DEFAULT_SCOPE
        end
      end
    end
  end
end
