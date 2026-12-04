# frozen_string_literal: true

describe Gallery do
  let(:app) { Sinatra::Application }

  context 'when gallery is found' do
    before do
      create(:gallery)
    end

    let(:response) { get '/g/known-gallery' }

    it 'returns status 200 OK' do
      expect(response).to be_ok
    end
  end

  context 'when gallery is empty' do
    before do
      create(:gallery)
    end

    let(:response) { get '/g/known-gallery' }

    it 'says there are no photos' do
      expect(response.body).to include('There are no photos here yet.')
    end

    it 'leaves out the slideshow' do
      expect(response.body).not_to include('id="blueimp-gallery"', "getElementById('links')")
    end
  end

  context 'when gallery has photos' do
    before do
      gallery = create(:gallery)
      create(:photo, gallery_id: gallery.id, filename: '2021/03/second.jpg', created_at: Time.utc(2021, 3, 2))
      create(:photo, gallery_id: gallery.id, filename: '2021/03/first.jpg', created_at: Time.utc(2021, 3, 1))
    end

    let(:response) { get '/g/known-gallery' }

    it 'loads the thumbnails as people scroll' do
      expect(response.body.scan(/<img [^>]*>/)).to all(include('loading="lazy"'))
    end

    it 'sets up the slideshow' do
      expect(response.body).to include("getElementById('links')")
    end

    it 'shows them oldest first' do
      expect(response.body.index('2021/03/first.jpg')).to be < response.body.index('2021/03/second.jpg')
    end
  end

  context 'when titles contain HTML' do
    before do
      gallery = create(:gallery, title: 'Rock & <b>Roll</b>')
      create(:photo, gallery_id: gallery.id, title: '"Quoted" <i>title</i>')
    end

    let(:response) { get '/g/known-gallery' }

    it 'escapes the gallery title' do
      expect(response.body).to include('Rock &amp; &lt;b&gt;Roll&lt;/b&gt;')
    end

    it 'escapes photo titles in attributes' do
      expect(response.body).to include('alt="&quot;Quoted&quot; &lt;i&gt;title&lt;/i&gt;"')
    end
  end

  context 'when a filename needs encoding' do
    before do
      gallery = create(:gallery)
      create(:photo, gallery_id: gallery.id, filename: "2021/03/a b's (1).jpg")
    end

    let(:response) { get '/g/known-gallery' }

    it 'encodes it in the link to the image' do
      expect(response.body).to include('href="/p/2021/03/a%20b%27s%20%281%29.jpg"')
    end

    it 'encodes it in the thumbnail' do
      expect(response.body).to include('src="/t/2021/03/a%20b%27s%20%281%29.jpg"')
    end

    it 'encodes it in the header background' do
      expect(response.body).to include("url('/p/2021/03/a%20b%27s%20%281%29.jpg')")
    end
  end

  context 'when another gallery has the same slug' do
    before do
      create(:gallery)
    end

    it "can't be created" do
      expect { create(:gallery) }.to raise_error(Sequel::UniqueConstraintViolation)
    end
  end

  context 'when gallery is not found' do
    let(:response) { get '/g/unknown-gallery' }

    it 'returns status 404 NOT FOUND' do
      expect(response.status).to eq(404)
    end
  end
end
