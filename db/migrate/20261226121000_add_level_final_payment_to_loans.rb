class AddLevelFinalPaymentToLoans < ActiveRecord::Migration[8.1]
  def change
    add_column :loans, :level_final_payment, :boolean, default: false, null: false
  end
end
