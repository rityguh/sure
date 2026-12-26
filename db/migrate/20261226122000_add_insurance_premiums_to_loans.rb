class AddInsurancePremiumsToLoans < ActiveRecord::Migration[8.1]
  CONSTRAINT = "chk_loans_insurance_rate_type"

  def up
    add_column :loans, :insurance_premiums, :decimal, precision: 19, scale: 4, array: true, default: [], null: false
    replace_type_constraint %w[level_term decreasing_life insurer_table]
  end

  def down
    execute "UPDATE loans SET insurance_rate_type = NULL WHERE insurance_rate_type = 'insurer_table'"
    replace_type_constraint %w[level_term decreasing_life]
    remove_column :loans, :insurance_premiums
  end

  private
    def replace_type_constraint(types)
      remove_check_constraint :loans, name: CONSTRAINT
      list = types.map { |type| connection.quote(type) }.join(", ")
      add_check_constraint :loans, "insurance_rate_type IS NULL OR insurance_rate_type IN (#{list})", name: CONSTRAINT
    end
end
