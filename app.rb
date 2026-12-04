# frozen_string_literal: true

require 'dotenv'
require 'erb'
require 'fog/aws'
require 'sequel'
require 'sinatra'
require 'will_paginate'
require 'will_paginate/sequel'

Dotenv.load

DB = Sequel.connect(test? ? 'sqlite://db/photos_test.db' : ENV.fetch('DATABASE_URL'))
DB.extension(:pagination)
require './lib/photos'

set :public_folder, "#{File.dirname(__FILE__)}/public"
# Escape everything a view outputs with <%= %>. Use <%== %> for HTML that's
# already safe, such as a rendered template or will_paginate's links.
set :erb, escape_html: true
before do
  headers 'X-Clacks-Overhead' => 'GNU Terry Pratchett'
end

get '/' do
  page = Integer(params.fetch(:page, 1), exception: false)
  return not_found unless page&.positive?

  @photos = Photo
            .where(gallery_id: nil)
            .reverse(:created_at)
            .paginate(page, 10)
  erb :index
end

# How long browsers and nginx may keep an image before checking it again.
IMAGE_MAX_AGE = 7 * 24 * 60 * 60

helpers do
  # A date like "Tuesday, March 2nd 2021".
  def long_date(time)
    day = time.day
    suffix = (11..13).cover?(day) ? 'th' : { 1 => 'st', 2 => 'nd', 3 => 'rd' }.fetch(day % 10, 'th')
    time.strftime("%A, %B #{day}#{suffix} %Y")
  end

  # The path to a photo's image (prefix 'p') or thumbnail (prefix 't'), with
  # each part of the filename percent-encoded so it's safe in a URL or CSS.
  def image_path(prefix, photo)
    "/#{prefix}/#{photo.filename.split('/').map { |part| ERB::Util.url_encode(part) }.join('/')}"
  end

  def requested_photo
    Photo
      .where(filename: "#{params[:year]}/#{params[:month]}/#{params[:splat].first}")
      .first
  end

  # Sends a file from the bucket with caching headers. A browser or nginx
  # that already has this version gets a 304 instead of the image.
  def send_image(file)
    return not_found if file.nil?

    cache_control :public, max_age: IMAGE_MAX_AGE
    etag file.etag.delete('"') if file.etag
    last_modified file.last_modified
    content_type 'image/jpeg'
    file.body
  end
end

get '/p/:year/:month/*' do
  send_image(requested_photo&.image)
end

get '/t/:year/:month/*' do
  send_image(requested_photo&.thumb)
end

get '/g/:slug' do
  @gallery = Gallery.where(slug: params[:slug]).first
  return not_found if @gallery.nil?

  erb :gallery
end

not_found do
  status 404
  erb :oops
end
