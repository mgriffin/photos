# frozen_string_literal: true

# Galleries are looked up by slug, so two galleries can't share one.
Sequel.migration do
  change do
    alter_table(:galleries) do
      add_index :slug, unique: true
    end
  end
end
