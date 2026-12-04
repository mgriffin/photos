# frozen_string_literal: true

describe 'the home page', type: :request do
  let(:app) { Sinatra::Application }
  let(:response) { get '/' }

  context 'when you GET /' do
    it 'returns status 200 OK' do
      expect(response).to be_ok
    end
  end

  context 'when you GET a later page' do
    let(:response) { get '/?page=2' }

    it 'returns status 200 OK' do
      expect(response).to be_ok
    end
  end

  %w[0 -1 abc 1.5].each do |page|
    context "when you GET /?page=#{page}" do
      let(:response) { get "/?page=#{page}" }

      it 'returns status 404 NOT FOUND' do
        expect(response.status).to eq(404)
      end
    end
  end
end
