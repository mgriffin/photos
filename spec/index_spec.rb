# frozen_string_literal: true

describe 'the home page', type: :request do
  let(:app) { Sinatra::Application }
  let(:response) { get '/' }

  context 'when you GET /' do
    it 'returns status 200 OK' do
      expect(response).to be_ok
    end
  end

  context 'when a photo title contains HTML' do
    before do
      create(:photo, title: '<script>alert(1)</script>')
    end

    it 'escapes it' do
      expect(response.body).to include('&lt;script&gt;alert(1)&lt;/script&gt;')
    end

    it 'still renders the layout as HTML' do
      expect(response.body).to include('<!DOCTYPE html>')
    end
  end

  context 'when there are photos' do
    before do
      [1, 2, 3, 11, 22].each do |day|
        create(:photo, filename: "2021/03/#{day}.jpg", created_at: Time.new(2021, 3, day, 12))
      end
    end

    it 'loads the first photo straight away and the rest as people scroll' do
      lazy = response.body.scan(/<img [^>]*>/).map { |img| img.include?('loading="lazy"') }
      expect(lazy).to eq([false, true, true, true, true])
    end

    it 'shows when each was taken' do
      expect(response.body).to include(
        'Monday, March 1st 2021', 'Tuesday, March 2nd 2021', 'Wednesday, March 3rd 2021',
        'Thursday, March 11th 2021', 'Monday, March 22nd 2021'
      )
    end
  end

  context 'when there is more than one page' do
    before do
      11.times { |i| create(:photo, filename: "2021/03/#{i}.jpg") }
    end

    it 'renders the page links as HTML' do
      expect(response.body).to include('<div role="navigation" aria-label="Pagination" class="pagination">')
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
