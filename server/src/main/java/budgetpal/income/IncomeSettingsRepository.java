package budgetpal.income;

import java.util.Optional;

import org.springframework.data.repository.CrudRepository;

public interface IncomeSettingsRepository extends CrudRepository<IncomeSettings, Integer> {
    Optional<IncomeSettings> findByUserId(Integer userId);
}
