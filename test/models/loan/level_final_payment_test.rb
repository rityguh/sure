require "test_helper"

class Loan::LevelFinalPaymentTest < ActiveSupport::TestCase
  START = Date.new(2026, 1, 18)

  test "without the option the last instalment settles the residue" do
    assert_equal BigDecimal("253.40"), schedule.payments.last.payment.amount
  end

  test "a level last instalment books the residue as interest, negative if need be" do
    last = schedule(level_final_payment: true).payments.last

    assert_equal BigDecimal("252.94"), last.payment.amount
    assert_equal BigDecimal("-0.04"), last.interest.amount
    assert_equal 0, last.ending_balance.amount
  end

  test "the principal still adds up to the loan" do
    payments = schedule(level_final_payment: true).payments

    assert_equal 50_000, payments.sum { _1.principal.amount }
  end

  test "a balance larger than a rounding residue is still settled by the last payment" do
    changes = [ { date: START >> 1, extra_repayment: nil, balance: nil, payment: "200" } ]
    last = schedule(level_final_payment: true, term_changes: changes).payments.last

    assert_operator last.payment.amount, :>, 1_000
    assert_equal 0, last.ending_balance.amount
  end

  test "an interest free loan repays its residue as principal" do
    last = schedule(principal: 1_000, rate: 0, months: 3, level_final_payment: true).payments.last

    assert_equal BigDecimal("333.34"), last.payment.amount
    assert_equal 0, last.interest.amount
  end

  test "a borrower on contract is projected to repay a level last instalment" do
    travel_to Date.new(2026, 1, 20) do
      account = Account.create_and_sync({
        family: families(:dylan_family), name: "Loan", balance: 50_000, currency: "EUR", accountable_type: "Loan",
        accountable_attributes: { rate_type: "fixed", interest_rate: 2, term_months: 240, start_date: START,
                                  initial_balance: 50_000, level_final_payment: true }
      }, skip_initial_sync: true)

      assert account.accountable.payoff_projection.converged?
    end
  end

  private
    def schedule(principal: 50_000, rate: 2, months: 240, **options)
      Loan::AmortizationSchedule.new(principal: principal, annual_rate: rate, term_months: months,
                                     start_date: START, currency: "EUR", **options)
    end
end
