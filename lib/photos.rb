# frozen_string_literal: true

Sequel::Model.plugin :timestamps

Dir['./lib/models/*.rb'].each do |file|
  require file
end
