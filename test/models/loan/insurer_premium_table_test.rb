require "test_helper"

class Loan::InsurerPremiumTableTest < ActiveSupport::TestCase
  test "the insurer's table sets the premium year by year" do
    loan = create_loan(insurance_premium_rows: [ "5,10", "6.20", "" ])
    premiums = loan.insurance.premiums.map { _1.amount.amount }

    assert_equal BigDecimal("5.10"), premiums[11]
    assert_equal BigDecimal("6.20"), premiums[12]
    assert_equal 0, premiums[24]
    assert_equal BigDecimal("135.60"), loan.insurance.total.amount
  end

  test "the table is ignored under another insurance type" do
    loan = create_loan(insurance_rate_type: "level_term", insurance_rate: 0.12, insurance_premium_rows: [ "5,10" ])

    assert_equal BigDecimal("1.00"), loan.insurance.premiums.first.amount.amount
  end

  test "an unreadable or missing amount is refused and kept for the form" do
    [ [ "5,10", "abc" ], [ "5,10", "", "6" ], [ "-1" ] ].each do |rows|
      error = assert_raises(ActiveRecord::RecordInvalid) { create_loan(insurance_premium_rows: rows) }

      assert error.record.errors.full_messages.any? { _1.include?("Insurance premiums") }
    end
  end

  test "the form gets amounts back in the user's number format" do
    loan = create_loan(insurance_premium_rows: [ "5,1", "0.0625" ])

    assert_equal [ "5.10", "0.0625" ], loan.insurance_premium_rows
    I18n.with_locale(:fr) { assert_equal [ "5,10", "0,0625" ], loan.insurance_premium_rows }
  end

  test "submitting no rows clears the table" do
    loan = create_loan(insurance_premium_rows: [ "5,10" ])
    loan.update!(insurance_premium_rows: [ "" ])

    assert_empty loan.reload.insurance_premiums
    assert_nil loan.insurance
  end

  private
    def create_loan(**attributes)
      Account.create_and_sync({
        family: families(:dylan_family), name: "Loan", balance: 10_000, currency: "EUR", accountable_type: "Loan",
        accountable_attributes: { rate_type: "fixed", interest_rate: 2, term_months: 36, start_date: Date.new(2026, 1, 18),
                                  initial_balance: 10_000, insurance_rate_type: "insurer_table" }.merge(attributes)
      }, skip_initial_sync: true).accountable
    end
end
