package budgetpal.income;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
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

@ExtendWith(MockitoExtension.class)
class IncomePlanServiceTest {

    private static final LocalDate DEC_1 = LocalDate.of(2026, 12, 1);
    private static final LocalDate DEC_31 = LocalDate.of(2026, 12, 31);

    @Mock
    private IncomePlanRepository incomePlanRepository;
    @Mock
    private IncomeSourceRepository incomeSourceRepository;
    @Mock
    private IncomeSourceService incomeSourceService;
    @Mock
    private TransactionRepository transactionRepository;
    @Mock
    private UserRepository userRepository;
    @InjectMocks
    private IncomePlanService service;

    private static HttpStatus statusOf(ResponseStatusException e) {
        return HttpStatus.valueOf(e.getStatusCode().value());
    }

    private static IncomeSource source(int id, String name) {
        IncomeSource s = new IncomeSource();
        s.setId(id);
        s.setName(name);
        return s;
    }

    private static IncomePlan plan(int id, IncomeSource source, String amount, LocalDate date) {
        IncomePlan p = new IncomePlan();
        p.setId(id);
        p.setIncomeSource(source);
        p.setMonth(DEC_1);
        p.setExpectedAmount(new BigDecimal(amount));
        p.setExpectedDate(date);
        return p;
    }

    private static Transaction income(IncomeSource source, double amount) {
        Transaction t = new Transaction();
        t.setType(TransactionType.INCOME);
        t.setAmount(amount);
        t.setIncomeSource(source);
        return t;
    }

    private void stubIncome(Transaction... transactions) {
        when(transactionRepository.findByUserIdAndTypeAndDateBetween(1, TransactionType.INCOME, DEC_1, DEC_31))
                .thenReturn(List.of(transactions));
    }

    // ---- upsert ----

    @Test
    void upsertCreatesPlanForFirstDayOfMonth() {
        IncomeSource salary = source(5, "Salary");
        when(userRepository.findById(1)).thenReturn(Optional.of(new User()));
        when(incomeSourceService.findOwned(1, 5)).thenReturn(salary);
        when(incomePlanRepository.findByIncomeSourceIdAndMonth(5, DEC_1)).thenReturn(Optional.empty());
        when(incomePlanRepository.saveAndFlush(any(IncomePlan.class))).thenAnswer(inv -> {
            IncomePlan p = inv.getArgument(0);
            p.setId(9);
            return p;
        });

        IncomePlanResponse response = service.upsert(1,
                new IncomePlanRequest(5, "2026-12", new BigDecimal("3000.50"), LocalDate.of(2026, 12, 15)));

        assertEquals(new IncomePlanResponse(9, 5, "2026-12", new BigDecimal("3000.50"), LocalDate.of(2026, 12, 15)),
                response);
    }

    @Test
    void upsertUpdatesExistingPlan() {
        IncomeSource salary = source(5, "Salary");
        IncomePlan existing = plan(9, salary, "100.00", LocalDate.of(2026, 12, 1));
        when(userRepository.findById(1)).thenReturn(Optional.of(new User()));
        when(incomeSourceService.findOwned(1, 5)).thenReturn(salary);
        when(incomePlanRepository.findByIncomeSourceIdAndMonth(5, DEC_1)).thenReturn(Optional.of(existing));
        when(incomePlanRepository.saveAndFlush(existing)).thenReturn(existing);

        IncomePlanResponse response = service.upsert(1,
                new IncomePlanRequest(5, "2026-12", new BigDecimal("250.00"), LocalDate.of(2026, 12, 20)));

        assertEquals(9, response.id());
        assertEquals(new BigDecimal("250.00"), existing.getExpectedAmount());
        assertEquals(LocalDate.of(2026, 12, 20), existing.getExpectedDate());
    }

    @Test
    void upsertDateOutsideMonthIs400() {
        when(userRepository.findById(1)).thenReturn(Optional.of(new User()));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> service.upsert(1, new IncomePlanRequest(5, "2026-12", BigDecimal.TEN, LocalDate.of(2027, 1, 1))));

        assertEquals(HttpStatus.BAD_REQUEST, statusOf(e));
        verify(incomePlanRepository, never()).saveAndFlush(any());
    }

    @Test
    void upsertBadMonthIs400() {
        when(userRepository.findById(1)).thenReturn(Optional.of(new User()));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> service.upsert(1, new IncomePlanRequest(5, "2026-13", BigDecimal.TEN, DEC_1)));

        assertEquals(HttpStatus.BAD_REQUEST, statusOf(e));
    }

    @Test
    void upsertAnotherUsersSourceIs404() {
        when(userRepository.findById(1)).thenReturn(Optional.of(new User()));
        when(incomeSourceService.findOwned(1, 5))
                .thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND, "Income source not found"));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> service.upsert(1, new IncomePlanRequest(5, "2026-12", BigDecimal.TEN, DEC_1)));

        assertEquals(HttpStatus.NOT_FOUND, statusOf(e));
        verify(incomePlanRepository, never()).saveAndFlush(any());
    }

    @Test
    void upsertUniqueViolationIs409() {
        IncomeSource salary = source(5, "Salary");
        when(userRepository.findById(1)).thenReturn(Optional.of(new User()));
        when(incomeSourceService.findOwned(1, 5)).thenReturn(salary);
        when(incomePlanRepository.findByIncomeSourceIdAndMonth(5, DEC_1)).thenReturn(Optional.empty());
        when(incomePlanRepository.saveAndFlush(any(IncomePlan.class))).thenThrow(new DataIntegrityViolationException("dup"));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> service.upsert(1, new IncomePlanRequest(5, "2026-12", BigDecimal.TEN, DEC_1)));

        assertEquals(HttpStatus.CONFLICT, statusOf(e));
    }

    // ---- delete ----

    @Test
    void deleteOwnedPlanRemovesIt() {
        IncomePlan p = plan(9, source(5, "Salary"), "10.00", DEC_1);
        when(incomePlanRepository.findByIdAndUserId(9, 1)).thenReturn(Optional.of(p));

        service.delete(1, 9);

        verify(incomePlanRepository).delete(p);
    }

    @Test
    void deleteOtherUsersPlanIs404() {
        when(incomePlanRepository.findByIdAndUserId(9, 1)).thenReturn(Optional.empty());

        ResponseStatusException e = assertThrows(ResponseStatusException.class, () -> service.delete(1, 9));

        assertEquals(HttpStatus.NOT_FOUND, statusOf(e));
        verify(incomePlanRepository, never()).delete(any());
    }

    // ---- getMonth ----

    @Test
    void getMonthBadFormatIs400() {
        ResponseStatusException e = assertThrows(ResponseStatusException.class, () -> service.getMonth(1, "12-2026"));

        assertEquals(HttpStatus.BAD_REQUEST, statusOf(e));
    }

    @Test
    void getMonthEmptyHasNoRowsAndZeroTotals() {
        when(incomePlanRepository.findByUserIdAndMonth(1, DEC_1)).thenReturn(List.of());
        stubIncome();
        when(incomeSourceRepository.findByUserIdOrderByNameAsc(1)).thenReturn(List.of(source(5, "Salary")));

        IncomeMonthResponse response = service.getMonth(1, "2026-12");

        assertEquals(List.of(), response.rows());
        assertEquals(new BigDecimal("0.00"), response.totalBudgeted());
        assertEquals(new BigDecimal("0.00"), response.totalActual());
    }

    @Test
    void getMonthPlanOnlyShowsZeroActual() {
        IncomeSource salary = source(5, "Salary");
        when(incomePlanRepository.findByUserIdAndMonth(1, DEC_1))
                .thenReturn(List.of(plan(9, salary, "3000.00", LocalDate.of(2026, 12, 15))));
        stubIncome();
        when(incomeSourceRepository.findByUserIdOrderByNameAsc(1)).thenReturn(List.of(salary));

        IncomeMonthResponse response = service.getMonth(1, "2026-12");

        assertEquals(List.of(new IncomeMonthRow(5, "Salary", new BigDecimal("3000.00"), LocalDate.of(2026, 12, 15),
                new BigDecimal("0.00"))), response.rows());
    }

    @Test
    void getMonthActualOnlyShowsZeroBudgetAndNullDate() {
        IncomeSource gig = source(6, "Gig");
        when(incomePlanRepository.findByUserIdAndMonth(1, DEC_1)).thenReturn(List.of());
        stubIncome(income(gig, 50.25));
        when(incomeSourceRepository.findByUserIdOrderByNameAsc(1)).thenReturn(List.of(gig));

        IncomeMonthRow row = service.getMonth(1, "2026-12").rows().get(0);

        assertEquals(new BigDecimal("0.00"), row.budgetedAmount());
        assertNull(row.expectedDate());
        assertEquals(new BigDecimal("50.25"), row.actualAmount());
    }

    @Test
    void getMonthSumsPerRowWithoutFloatDrift() {
        IncomeSource salary = source(5, "Salary");
        when(incomePlanRepository.findByUserIdAndMonth(1, DEC_1)).thenReturn(List.of());
        stubIncome(income(salary, 0.1), income(salary, 0.2), income(salary, 100.10), income(salary, 200.20));
        when(incomeSourceRepository.findByUserIdOrderByNameAsc(1)).thenReturn(List.of(salary));

        IncomeMonthResponse response = service.getMonth(1, "2026-12");

        assertEquals(new BigDecimal("300.60"), response.rows().get(0).actualAmount());
        assertEquals(new BigDecimal("300.60"), response.totalActual());
    }

    @Test
    void getMonthRoundsHalfUp() {
        IncomeSource salary = source(5, "Salary");
        when(incomePlanRepository.findByUserIdAndMonth(1, DEC_1)).thenReturn(List.of());
        stubIncome(income(salary, 10.005));
        when(incomeSourceRepository.findByUserIdOrderByNameAsc(1)).thenReturn(List.of(salary));

        assertEquals(new BigDecimal("10.01"), service.getMonth(1, "2026-12").rows().get(0).actualAmount());
    }

    @Test
    void getMonthUntaggedIncomeGoesToUnassignedRowLastAndTotalsReconcile() {
        IncomeSource salary = source(5, "Salary");
        IncomeSource bonus = source(6, "Bonus");
        when(incomePlanRepository.findByUserIdAndMonth(1, DEC_1))
                .thenReturn(List.of(plan(9, salary, "3000.00", LocalDate.of(2026, 12, 15))));
        stubIncome(income(salary, 2900.00), income(null, 40.00), income(null, 2.50));
        when(incomeSourceRepository.findByUserIdOrderByNameAsc(1)).thenReturn(List.of(bonus, salary));

        IncomeMonthResponse response = service.getMonth(1, "2026-12");

        assertEquals(2, response.rows().size());
        assertEquals("Salary", response.rows().get(0).sourceName());
        IncomeMonthRow unassigned = response.rows().get(1);
        assertNull(unassigned.sourceId());
        assertEquals("Unassigned", unassigned.sourceName());
        assertEquals(new BigDecimal("42.50"), unassigned.actualAmount());
        assertEquals(new BigDecimal("2942.50"), response.totalActual());
        assertEquals(new BigDecimal("3000.00"), response.totalBudgeted());
    }
}
