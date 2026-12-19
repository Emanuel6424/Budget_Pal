package budgetpal.income;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.YearMonth;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import budgetpal.income.IncomePlanController.IncomeMonthResponse;
import budgetpal.income.IncomePlanController.IncomeMonthRow;
import budgetpal.income.IncomePlanController.IncomePlanRequest;
import budgetpal.income.IncomePlanController.IncomePlanResponse;
import budgetpal.transaction.Transaction;
import budgetpal.transaction.TransactionRepository;
import budgetpal.transaction.TransactionType;
import budgetpal.user.User;
import budgetpal.user.UserRepository;

@Service
public class IncomePlanService {

    private static final String UNASSIGNED = "Unassigned";

    private final IncomePlanRepository incomePlanRepository;
    private final IncomeSourceRepository incomeSourceRepository;
    private final IncomeSourceService incomeSourceService;
    private final TransactionRepository transactionRepository;
    private final UserRepository userRepository;

    public IncomePlanService(IncomePlanRepository incomePlanRepository,
            IncomeSourceRepository incomeSourceRepository,
            IncomeSourceService incomeSourceService,
            TransactionRepository transactionRepository,
            UserRepository userRepository) {
        this.incomePlanRepository = incomePlanRepository;
        this.incomeSourceRepository = incomeSourceRepository;
        this.incomeSourceService = incomeSourceService;
        this.transactionRepository = transactionRepository;
        this.userRepository = userRepository;
    }

    @Transactional
    public IncomePlanResponse upsert(Integer userId, IncomePlanRequest request) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Unknown user"));
        YearMonth yearMonth = parseMonth(request.month());
        if (!YearMonth.from(request.expectedDate()).equals(yearMonth))
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "expectedDate must fall inside the month");

        IncomeSource source = incomeSourceService.findOwned(userId, request.incomeSourceId());
        LocalDate month = yearMonth.atDay(1);

        IncomePlan plan = incomePlanRepository.findByIncomeSourceIdAndMonth(source.getId(), month)
                .orElseGet(() -> {
                    IncomePlan created = new IncomePlan();
                    created.setUser(user);
                    created.setIncomeSource(source);
                    created.setMonth(month);
                    return created;
                });
        plan.setExpectedAmount(request.expectedAmount());
        plan.setExpectedDate(request.expectedDate());

        try {
            return toResponse(incomePlanRepository.saveAndFlush(plan));
        } catch (DataIntegrityViolationException e) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Income plan already exists for this source and month");
        }
    }

    // 404 for a plan that does not exist or belongs to another user (same answer, no leak).
    @Transactional
    public void delete(Integer userId, Integer planId) {
        IncomePlan plan = incomePlanRepository.findByIdAndUserId(planId, userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Income plan not found"));
        incomePlanRepository.delete(plan);
    }

    @Transactional(readOnly = true)
    public IncomeMonthResponse getMonth(Integer userId, String monthText) {
        YearMonth yearMonth = parseMonth(monthText);

        Map<Integer, IncomePlan> plansBySource = new HashMap<>();
        for (IncomePlan plan : incomePlanRepository.findByUserIdAndMonth(userId, yearMonth.atDay(1)))
            plansBySource.put(plan.getIncomeSource().getId(), plan);

        // Actual income per source id; the null key collects INCOME transactions with no source.
        Map<Integer, BigDecimal> actualBySource = new HashMap<>();
        for (Transaction t : transactionRepository.findByUserIdAndTypeAndDateBetween(
                userId, TransactionType.INCOME, yearMonth.atDay(1), yearMonth.atEndOfMonth())) {
            Integer sourceId = t.getIncomeSource() == null ? null : t.getIncomeSource().getId();
            actualBySource.merge(sourceId, toMoney(t.getAmount()), BigDecimal::add);
        }

        List<IncomeMonthRow> rows = new ArrayList<>();
        for (IncomeSource source : incomeSourceRepository.findByUserIdOrderByNameAsc(userId)) {
            IncomePlan plan = plansBySource.get(source.getId());
            BigDecimal actual = actualBySource.get(source.getId());
            if (plan == null && actual == null)
                continue;
            rows.add(new IncomeMonthRow(
                    source.getId(),
                    source.getName(),
                    plan == null ? zero() : plan.getExpectedAmount(),
                    plan == null ? null : plan.getExpectedDate(),
                    actual == null ? zero() : actual));
        }
        rows.sort(Comparator.comparing(IncomeMonthRow::sourceName));

        BigDecimal unassigned = actualBySource.get(null);
        if (unassigned != null)
            rows.add(new IncomeMonthRow(null, UNASSIGNED, zero(), null, unassigned));

        BigDecimal totalBudgeted = rows.stream().map(IncomeMonthRow::budgetedAmount).reduce(zero(), BigDecimal::add);
        BigDecimal totalActual = rows.stream().map(IncomeMonthRow::actualAmount).reduce(zero(), BigDecimal::add);
        return new IncomeMonthResponse(yearMonth.toString(), rows, totalBudgeted, totalActual);
    }

    // The only place a double amount becomes money: shortest decimal form, then scale 2 HALF_UP.
    private static BigDecimal toMoney(double amount) {
        return BigDecimal.valueOf(amount).setScale(2, RoundingMode.HALF_UP);
    }

    private static BigDecimal zero() {
        return BigDecimal.ZERO.setScale(2);
    }

    private static YearMonth parseMonth(String month) {
        try {
            return YearMonth.parse(month);
        } catch (DateTimeParseException | NullPointerException e) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "month must be yyyy-MM");
        }
    }

    private IncomePlanResponse toResponse(IncomePlan plan) {
        return new IncomePlanResponse(plan.getId(), plan.getIncomeSource().getId(),
                YearMonth.from(plan.getMonth()).toString(), plan.getExpectedAmount(), plan.getExpectedDate());
    }
}
