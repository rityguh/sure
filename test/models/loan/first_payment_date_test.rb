require "test_helper"

class Loan::FirstPaymentDateTest < ActiveSupport::TestCase
  START = Date.new(2026, 1, 18)
  FIRST = Date.new(2026, 2, 5)

  test "instalments fall due from the first payment date" do
    dates = create_loan(first_payment_date: FIRST).amortization_schedule.payments.map(&:date)

    assert_equal FIRST, dates.first
    assert_equal Date.new(2027, 1, 5), dates.last
  end

  test "without a first payment date instalments follow the start date" do
    dates = create_loan.amortization_schedule.payments.map(&:date)

    assert_equal Date.new(2026, 2, 18), dates.first
  end

  test "the first payment date moves dates but no amounts" do
    with_date = create_loan(first_payment_date: FIRST).amortization_schedule.payments.map(&:payment)
    without_date = create_loan.amortization_schedule.payments.map(&:payment)

    assert_equal without_date, with_date
  end

  test "months elapsed count payments from the first payment date" do
    loan = create_loan(first_payment_date: FIRST)

    assert_equal 0, loan.months_elapsed(as_of: FIRST - 1)
    assert_equal 1, loan.months_elapsed(as_of: FIRST)
  end

  test "a first payment date on or before origination is refused" do
    error = assert_raises(ActiveRecord::RecordInvalid) { create_loan(first_payment_date: START) }

    assert error.record.errors.full_messages.any? { _1.include?("first payment date") }
  end

  private
    def create_loan(**attributes)
      Account.create_and_sync({
        family: families(:dylan_family), name: "Loan", balance: 12_000, currency: "EUR", accountable_type: "Loan",
        accountable_attributes: { rate_type: "fixed", interest_rate: 2, term_months: 12, start_date: START,
                                  initial_balance: 12_000 }.merge(attributes)
      }, skip_initial_sync: true).accountable
    end
end
