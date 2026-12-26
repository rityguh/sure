class AddFirstPaymentDateToLoans < ActiveRecord::Migration[8.1]
  def change
    add_column :loans, :first_payment_date, :date
  end
end
