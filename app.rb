# frozen_string_literal: true

require 'dotenv'
require 'fog/aws'
require 'sequel'
require 'sinatra'
require 'will_paginate'
require 'will_paginate/sequel'

Dotenv.load

configure :production, :development do
  @db = Sequel.connect(ENV['DATABASE_URL'])
end

configure :test do
  @db = Sequel.connect('sqlite://db/photos_test.db')
end

@db.extension(:pagination)
require './lib/photos'

set :public_folder, "#{File.dirname(__FILE__)}/public"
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

get '/p/:year/:month/*' do
  photo = Photo
          .where(filename: "#{params[:year]}/#{params[:month]}/#{params[:splat].first}")
          .first
  image = photo&.image
  return not_found if image.nil?

  content_type 'image/jpeg'
  image
end

get '/t/:year/:month/*' do
  photo = Photo
          .where(filename: "#{params[:year]}/#{params[:month]}/#{params[:splat].first}")
          .first
  thumb = photo&.thumb
  return not_found if thumb.nil?

  content_type 'image/jpeg'
  thumb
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
