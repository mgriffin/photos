# frozen_string_literal: true

# A model class for users
class User < Sequel::Model
  one_to_many :photos
  one_to_many :galleries
end
