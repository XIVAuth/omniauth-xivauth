require 'spec_helper'

describe OmniAuth::Strategies::Xivauth do
  let(:access_token) { instance_double('OAuth2::AccessToken') }
  let(:granted_scope) { 'user' }
  let(:strategy_options) { {} }

  let(:user_data) { fixture('user.json') }
  let(:user_with_email_data) { fixture('user_with_email.json') }
  let(:character_single_data) { fixture('character_single.json') }
  let(:character_multiple_data) { fixture('character_multiple.json') }

  let(:app) { ->(_env) { [ 200, {}, [ 'Hello.' ] ] } }

  subject do
    OmniAuth::Strategies::Xivauth.new(app, 'appid', 'secret', strategy_options)
  end

  before do
    subject.call!(Rack::MockRequest.env_for('/auth/xivauth', 'rack.session' => {}))
    allow(subject).to receive(:access_token).and_return(access_token)
    allow(access_token).to receive(:params).and_return({ 'scope' => granted_scope })
    allow(access_token).to receive(:get).with('user').and_return(instance_double('OAuth2::Response', parsed: user_data))
    allow(access_token).to receive(:get).with('characters').and_return(instance_double('OAuth2::Response',
                                                                                       parsed: character_single_data))
  end

  describe '#authorize_params' do
    it 'sets the default scope when none is requested' do
      expect(subject.authorize_params[:scope]).to eq('user')
    end

    it 'passes through a requested scope' do
      subject.request.params['scope'] = 'user character'
      expect(subject.authorize_params[:scope]).to eq('user character')
    end
  end

  describe '#info' do
    context 'when user scope is granted' do
      it "returns the user's display name as :name" do
        expect(subject.info[:name]).to eq('StandardUserTest')
      end

      context 'when user:email scope is granted' do
        let(:granted_scope) { 'user user:email' }
        let(:user_data) { user_with_email_data }

        it 'includes email address as :email' do
          expect(subject.info[:email]).to eq('someuser@invalid.test')
        end

        it 'does not include email address if email is not verified' do
          user_data['email_verified'] = false
          expect(subject.info[:email]).to be_nil
        end
      end
    end

    context 'when character scope is granted without other scopes' do
      let(:granted_scope) { 'character' }

      it "returns the character's display name as :name" do
        expect(subject.info[:name]).to eq('Mikoto Jinba')
      end

      it "returns the character's portrait url as :image" do
        expect(subject.info[:image]).to eq(character_single_data.first['portrait_url'])
      end

      it "returns the character's world as :location" do
        expect(subject.info[:location]).to eq('Sharlayan')
      end

      it "returns the character's Lodestone profile url as :urls[:lodestone]" do
        expect(subject.info[:urls][:lodestone]).to eq('https://na.finalfantasyxiv.com/lodestone/character/32080755/')
      end

      it "returns the character's Lodestone ID as :lodestone_id" do
        expect(subject.info[:lodestone_id]).to eq('32080755')
      end
    end
  end

  describe '#uid' do
    context 'when user scope is granted' do
      it "returns the user's UUID" do
        expect(subject.uid).to eq('53f5faa3-3a9a-4d1e-91e5-80626b1a7da1')
      end
    end

    context 'when character scope is granted without other scopes' do
      let(:granted_scope) { 'character' }

      it "returns the character's persistent key" do
        expect(subject.uid).to eq('7bBfWdAGQYQ3mtHzalpgQOyFdTk')
      end
    end
  end

  describe '#extra' do
    context 'when user is granted' do
      it 'exposes the raw response in extra[:user]' do
        expect(subject.extra[:user]).to eq(user_data)
      end

      it 'exposes the raw response in extra[:raw_info]' do
        expect(subject.extra[:raw_info]).to eq(user_data)
      end

      it 'does not fetch or expose character data' do
        expect(access_token).not_to receive(:get).with('characters')
        expect(subject.extra[:characters]).to be_nil
      end
    end

    context 'when user & character scope granted' do
      let(:granted_scope) { 'user character' }

      before do
        allow(access_token).to receive(:get).with('characters').and_return(
          instance_double('OAuth2::Response', parsed: character_multiple_data)
        )
      end

      it 'exposes the raw character response in extra[:characters]' do
        expect(subject.extra[:characters]).to eq(character_multiple_data)
      end
    end

    context 'when only character scope granted' do
      let(:granted_scope) { 'character' }

      before do
        allow(access_token).to receive(:get).with('characters').and_return(
          instance_double('OAuth2::Response', parsed: character_single_data)
        )
      end

      it 'exposes the raw character response in extra[:raw_info]' do
        expect(subject.extra[:raw_info]).to eq(character_single_data.first)
      end
    end

    context 'when character:all scope is granted' do
      let(:granted_scope) { 'character:all' }

      before do
        allow(access_token).to receive(:get).with('characters').and_return(
          instance_double('OAuth2::Response', parsed: character_multiple_data)
        )
      end

      it 'exposes the raw character response in extra[:characters]' do
        expect(subject.extra[:characters]).to eq(character_multiple_data)
      end
    end
  end

  context 'edge cases' do
    context 'when user:email granted but user is not' do
      let(:granted_scope) { 'user:email character' }

      it 'should still return character identity as info' do
        expect(subject.info[:name]).to eq('Mikoto Jinba')
      end

      it 'should not return email address' do
        expect(subject.info[:email]).to be_nil
      end
    end

    # This'd be an xivauth-side bug, but we should still handle it.
    context 'if character granted, but received multiple characters' do
      let(:granted_scope) { 'character' }

      before do
        allow(access_token).to receive(:get).with('characters').and_return(
          instance_double('OAuth2::Response', parsed: character_multiple_data)
        )
      end

      it "should return the first character's identity as info" do
        expect(subject.info[:name]).to eq("M'naago Rahz")
      end
    end

    context 'only character:all scope granted' do
      let(:granted_scope) { 'character:all' }

      it 'should return an empty info hash' do
        expect(subject.info).to eq({})
      end
    end

    context 'both character and character:all scopes granted' do
      let(:granted_scope) { 'character character:all' }

      before do
        allow(access_token).to receive(:get).with('characters').and_return(
          instance_double('OAuth2::Response', parsed: character_multiple_data)
        )
      end

      it 'should return an empty info hash' do
        expect(subject.info).to eq({})
      end

      it 'should expose the raw character response in extra[:characters]' do
        expect(subject.extra[:characters]).to eq(character_multiple_data)
      end
    end
  end
end
