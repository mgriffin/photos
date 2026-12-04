# frozen_string_literal: true

# A model class for photos
class Photo < Sequel::Model
  many_to_one :gallery
  many_to_one :user

  # One S3 connection per process, shared by every photo, so requests can
  # reuse it instead of opening a new one each time.
  def self.storage
    @storage ||= Fog::Storage.new({
                                    provider: 'AWS',
                                    aws_access_key_id: ENV.fetch('AWS_ACCESS_KEY_ID', nil),
                                    aws_secret_access_key: ENV.fetch('AWS_SECRET_ACCESS_KEY', nil),
                                    region: ENV.fetch('AWS_REGION', nil),
                                    endpoint: ENV.fetch('ENDPOINT', nil)
                                  })
  end

  def aws
    self.class.storage
  end

  # The image's file in the bucket, or nil if it isn't there.
  def image
    fetch(filename)
  end

  # The thumbnail's file in the bucket, or nil if it isn't there.
  def thumb
    fetch("t/#{filename}")
  end

  private

  def fetch(key)
    aws
      .directories
      .new(key: ENV.fetch('AWS_BUCKET', nil))
      .files
      .get(key)
  end
end
