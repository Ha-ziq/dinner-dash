# Safe to run many times: every file finds existing records before creating new ones.
load Rails.root.join("db/seeds/users.rb")
load Rails.root.join("db/seeds/menu.rb")
load Rails.root.join("db/seeds/orders.rb")
