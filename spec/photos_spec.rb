# frozen_string_literal: true

describe Photo do
  let(:app) { Sinatra::Application }
  let(:filename) { attributes_for(:photo)[:filename] }
  let(:bucket) { described_class.storage.directories.new(key: ENV.fetch('AWS_BUCKET', nil)) }

  before do
    Fog.mock!
    Fog::Mock.reset
    described_class.storage.directories.create(key: ENV.fetch('AWS_BUCKET', nil))
  end

  shared_examples 'an image route' do |route, key_prefix|
    before do
      bucket.files.create(key: "#{key_prefix}#{filename}", body: 'jpeg')
    end

    context 'when the image is found' do
      before do
        create(:photo)
      end

      let(:response) { get "#{route}#{filename}" }

      it 'returns status 200 OK' do
        expect(response).to be_ok
      end

      it 'returns the image' do
        expect(response.body).to eq('jpeg')
      end

      it 'lets browsers and nginx cache it for a week' do
        expect(response.headers['Cache-Control']).to include('public', 'max-age=604800')
      end

      it 'sends an ETag and Last-Modified' do
        expect(response.headers).to include('ETag', 'Last-Modified')
      end
    end

    context 'when the browser already has that version' do
      before do
        create(:photo)
      end

      let(:etag) { get("#{route}#{filename}").headers['ETag'] }
      let(:response) { get "#{route}#{filename}", {}, 'HTTP_IF_NONE_MATCH' => etag }

      it 'returns status 304 NOT MODIFIED' do
        expect(response.status).to eq(304)
      end
    end

    context 'when the photo is in the database but not the bucket' do
      before do
        create(:photo, filename: '2021/03/missing.jpg')
      end

      let(:response) { get "#{route}2021/03/missing.jpg" }

      it 'returns status 404 NOT FOUND' do
        expect(response.status).to eq(404)
      end
    end

    context 'when the filename needs encoding' do
      before do
        bucket.files.create(key: "#{key_prefix}2021/03/a b's (1).jpg", body: 'spaced')
        create(:photo, filename: "2021/03/a b's (1).jpg")
      end

      let(:response) { get "#{route}2021/03/a%20b%27s%20%281%29.jpg" }

      it 'decodes the URL to find it' do
        expect(response.body).to eq('spaced')
      end
    end

    context 'when the photo is not found' do
      let(:response) { get "#{route}2020/10/unknown.jpg" }

      it 'returns status 404 NOT FOUND' do
        expect(response.status).to eq(404)
      end
    end
  end

  describe 'the full-size image' do
    it_behaves_like 'an image route', '/p/', ''
  end

  describe 'the thumbnail' do
    it_behaves_like 'an image route', '/t/', 't/'
  end
end
