# frozen_string_literal: true

Sequel::Model.plugin :timestamps

# A model class for photos
class Photo < Sequel::Model
  many_to_one :gallery
  many_to_one :photo

  def aws
    @aws ||= Fog::Storage.new({
                                provider: 'AWS',
                                aws_access_key_id: ENV['AWS_ACCESS_KEY_ID'],
                                aws_secret_access_key: ENV['AWS_SECRET_ACCESS_KEY'],
                                region: ENV['AWS_REGION'],
                                endpoint: ENV['ENDPOINT']
                              })
  end

  # The image's bytes, or nil if it isn't in the bucket.
  def image
    fetch(filename)
  end

  # The thumbnail's bytes, or nil if it isn't in the bucket.
  def thumb
    fetch("t/#{filename}")
  end

  private

  def fetch(key)
    aws
      .directories
      .new(key: ENV['AWS_BUCKET'])
      .files
      .get(key)
      &.body
  end
end
