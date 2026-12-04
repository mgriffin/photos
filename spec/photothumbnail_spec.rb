# frozen_string_literal: true

describe Photo do
  let(:app) { Sinatra::Application }

  before do
    Fog.mock!
    Fog::Mock.reset

    dir = described_class.new.aws.directories.create(
      key: ENV.fetch('AWS_BUCKET', nil)
    )
    dir.files.create(key: "t/#{attributes_for(:photo)[:filename]}", body: 'jpeg')
  end

  context 'when thumbnail is found' do
    before do
      create(:photo)
    end

    let(:response) { get "/t/#{attributes_for(:photo)[:filename]}" }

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

    let(:etag) { get(url).headers['ETag'] }
    let(:response) { get url, {}, 'HTTP_IF_NONE_MATCH' => etag }
    let(:url) { "/t/#{attributes_for(:photo)[:filename]}" }

    it 'returns status 304 NOT MODIFIED' do
      expect(response.status).to eq(304)
    end
  end

  context 'when the photo is in the database but not the bucket' do
    before do
      create(:photo, filename: '2021/03/missing.jpg')
    end

    let(:response) { get '/t/2021/03/missing.jpg' }

    it 'returns status 404 NOT FOUND' do
      expect(response.status).to eq(404)
    end
  end

  context 'when thumbnail is not found' do
    let(:response) { get '/t/2020/10/unknown.jpg' }

    it 'returns status 404 NOT FOUND' do
      expect(response.status).to eq(404)
    end
  end
end
