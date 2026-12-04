# frozen_string_literal: true

Sequel.migration do
  up do
    create_table(:galleries) do
      primary_key :id
      String :title
      String :slug
      DateTime :created_at
    end

    alter_table(:photos) do
      add_foreign_key :gallery_id, :galleries
    end
  end

  down do
    alter_table(:photos) do
      drop_foreign_key :gallery_id
    end

    drop_table(:galleries)
  end
end
