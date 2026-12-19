package budgetpal.income;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;

public interface IncomeSourceRepository extends JpaRepository<IncomeSource, Integer> {
    List<IncomeSource> findByUserIdOrderByNameAsc(Integer userId);

    Optional<IncomeSource> findByIdAndUserId(Integer id, Integer userId);

    boolean existsByUserIdAndName(Integer userId, String name);

    boolean existsByUserIdAndNameAndIdNot(Integer userId, String name, Integer id);
}
