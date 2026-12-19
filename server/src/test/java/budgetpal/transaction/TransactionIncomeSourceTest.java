package budgetpal.transaction;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.time.LocalDate;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.server.ResponseStatusException;

import budgetpal.account.Account;
import budgetpal.account.AccountService;
import budgetpal.category.Category;
import budgetpal.category.CategoryRepository;
import budgetpal.income.IncomeSource;
import budgetpal.income.IncomeSourceService;
import budgetpal.transaction.TransactionController.NewTransactionRequest;
import budgetpal.transaction.TransactionController.TransactionResponse;
import budgetpal.transaction.TransactionController.UpdateTransactionRequest;
import budgetpal.user.User;
import budgetpal.user.UserService;

@ExtendWith(MockitoExtension.class)
class TransactionIncomeSourceTest {

    @Mock
    private TransactionService transactionService;
    @Mock
    private UserService userService;
    @Mock
    private AccountService accountService;
    @Mock
    private CategoryRepository categoryRepository;
    @Mock
    private IncomeSourceService incomeSourceService;

    private TransactionController controller;
    private User user;
    private Account account;
    private Category category;
    private IncomeSource source;

    @BeforeEach
    void setUp() {
        controller = new TransactionController(transactionService, userService, accountService,
                categoryRepository, incomeSourceService);
        user = new User();
        user.setId(1);
        account = new Account();
        account.setId(10);
        account.setUser(user);
        category = new Category();
        category.setId(3);
        source = new IncomeSource();
        source.setId(5);
    }

    private static HttpStatus statusOf(ResponseStatusException e) {
        return HttpStatus.valueOf(e.getStatusCode().value());
    }

    private NewTransactionRequest newRequest(TransactionType type, Integer sourceId) {
        return new NewTransactionRequest(1, 10, LocalDate.of(2026, 1, 1), "d", "m", 100.0, type, 3, sourceId);
    }

    private void stubCreateLookups() {
        when(userService.findById(1)).thenReturn(Optional.of(user));
        when(accountService.findById(10)).thenReturn(Optional.of(account));
        when(categoryRepository.findById(3)).thenReturn(Optional.of(category));
    }

    private Transaction existing(TransactionType type, IncomeSource tagged) {
        Transaction t = new Transaction(user, account, LocalDate.of(2026, 1, 1), "d", "m", 100.0, type, category);
        t.setId(20);
        t.setIncomeSource(tagged);
        return t;
    }

    private UpdateTransactionRequest updateRequest(TransactionType type, Integer sourceId) {
        return new UpdateTransactionRequest(1, null, null, null, null, null, type, null, sourceId);
    }

    @Test
    void createIncomeWithSourceTagsIt() {
        stubCreateLookups();
        when(incomeSourceService.findOwned(1, 5)).thenReturn(source);
        when(transactionService.toTransactionResponseBuilder(any())).thenAnswer(inv -> {
            Transaction t = inv.getArgument(0);
            return new TransactionResponse(null, 10, t.getDate(), "d", "m", 100.0, t.getType(), 3,
                    t.getIncomeSource().getId());
        });

        ResponseEntity<TransactionResponse> response = controller.newTransaction(
                newRequest(TransactionType.INCOME, 5));

        assertEquals(HttpStatus.CREATED, response.getStatusCode());
        assertEquals(5, response.getBody().incomeSourceId());
    }

    @Test
    void createExpenseWithSourceIs400AndSavesNothing() {
        stubCreateLookups();

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> controller.newTransaction(newRequest(TransactionType.EXPENSE, 5)));

        assertEquals(HttpStatus.BAD_REQUEST, statusOf(e));
        verify(transactionService, never()).save(any());
    }

    @Test
    void createWithAnotherUsersSourceIs404AndSavesNothing() {
        stubCreateLookups();
        when(incomeSourceService.findOwned(1, 5))
                .thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> controller.newTransaction(newRequest(TransactionType.INCOME, 5)));

        assertEquals(HttpStatus.NOT_FOUND, statusOf(e));
        verify(transactionService, never()).save(any());
    }

    @Test
    void createWithoutSourceStillWorks() {
        stubCreateLookups();

        ResponseEntity<TransactionResponse> response = controller.newTransaction(
                newRequest(TransactionType.EXPENSE, null));

        assertEquals(HttpStatus.CREATED, response.getStatusCode());
        verify(transactionService).save(any());
    }

    @Test
    void updateIncomeTransactionSetsSource() {
        Transaction t = existing(TransactionType.INCOME, null);
        when(transactionService.findById(20)).thenReturn(Optional.of(t));
        when(incomeSourceService.findOwned(1, 5)).thenReturn(source);

        controller.updateTransaction(20, updateRequest(null, 5));

        assertEquals(source, t.getIncomeSource());
        verify(transactionService).update(t);
    }

    @Test
    void updateSwitchToExpenseClearsSource() {
        Transaction t = existing(TransactionType.INCOME, source);
        when(transactionService.findById(20)).thenReturn(Optional.of(t));

        controller.updateTransaction(20, updateRequest(TransactionType.EXPENSE, null));

        assertEquals(TransactionType.EXPENSE, t.getType());
        assertNull(t.getIncomeSource());
        verify(transactionService).update(t);
    }

    @Test
    void updateSwitchToExpenseWithSourceIs400() {
        Transaction t = existing(TransactionType.INCOME, source);
        when(transactionService.findById(20)).thenReturn(Optional.of(t));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> controller.updateTransaction(20, updateRequest(TransactionType.EXPENSE, 5)));

        assertEquals(HttpStatus.BAD_REQUEST, statusOf(e));
        verify(transactionService, never()).update(any());
    }

    @Test
    void updateSourceOnExistingExpenseIs400() {
        Transaction t = existing(TransactionType.EXPENSE, null);
        when(transactionService.findById(20)).thenReturn(Optional.of(t));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> controller.updateTransaction(20, updateRequest(null, 5)));

        assertEquals(HttpStatus.BAD_REQUEST, statusOf(e));
    }

    @Test
    void updateSwitchExpenseToIncomeWithSourceTagsIt() {
        Transaction t = existing(TransactionType.EXPENSE, null);
        when(transactionService.findById(20)).thenReturn(Optional.of(t));
        when(incomeSourceService.findOwned(1, 5)).thenReturn(source);

        controller.updateTransaction(20, updateRequest(TransactionType.INCOME, 5));

        assertEquals(source, t.getIncomeSource());
    }

    @Test
    void updateWithAnotherUsersSourceIs404() {
        Transaction t = existing(TransactionType.INCOME, null);
        when(transactionService.findById(20)).thenReturn(Optional.of(t));
        when(incomeSourceService.findOwned(1, 5))
                .thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> controller.updateTransaction(20, updateRequest(null, 5)));

        assertEquals(HttpStatus.NOT_FOUND, statusOf(e));
        verify(transactionService, never()).update(any());
    }
}
