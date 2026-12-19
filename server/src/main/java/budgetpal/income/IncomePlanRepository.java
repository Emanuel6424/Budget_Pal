package budgetpal.income;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;

public interface IncomePlanRepository extends JpaRepository<IncomePlan, Integer> {
    List<IncomePlan> findByUserIdAndMonth(Integer userId, LocalDate month);

    Optional<IncomePlan> findByIdAndUserId(Integer id, Integer userId);

    Optional<IncomePlan> findByIncomeSourceIdAndMonth(Integer incomeSourceId, LocalDate month);
}
