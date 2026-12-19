package budgetpal.transaction;

import org.springframework.data.repository.CrudRepository;

import java.time.LocalDate;
import java.util.List;

public interface TransactionRepository extends CrudRepository<Transaction, Integer> {
    List<Transaction> findByAccountId(Integer id);

    List<Transaction> findByAccountIdAndDateBetween(Integer accountId, LocalDate startDate, LocalDate endDate);

    List<Transaction> findByUserIdAndCategoryIdAndDateBetween(Integer userId, Integer categoryId, LocalDate statDate,
            LocalDate endDate);

    List<Transaction> findByUserIdAndTypeAndDateBetween(Integer userId, TransactionType type, LocalDate startDate,
            LocalDate endDate);

    List<Transaction> findByUserIdAndDateBetween(Integer userId, LocalDate currentDate1,
            LocalDate currentDate2);
}
