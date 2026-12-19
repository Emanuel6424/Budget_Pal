package budgetpal.income;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.Optional;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import budgetpal.income.IncomeSourceController.IncomeSourceRequest;
import budgetpal.income.IncomeSourceController.IncomeSourceResponse;
import budgetpal.user.User;
import budgetpal.user.UserRepository;

@ExtendWith(MockitoExtension.class)
class IncomeSourceServiceTest {

    @Mock
    private IncomeSourceRepository incomeSourceRepository;
    @Mock
    private UserRepository userRepository;
    @InjectMocks
    private IncomeSourceService service;

    private static HttpStatus statusOf(ResponseStatusException e) {
        return HttpStatus.valueOf(e.getStatusCode().value());
    }

    @Test
    void createTrimsNameAndSaves() {
        when(userRepository.findById(1)).thenReturn(Optional.of(new User()));
        when(incomeSourceRepository.existsByUserIdAndName(1, "Salary")).thenReturn(false);
        when(incomeSourceRepository.saveAndFlush(any(IncomeSource.class))).thenAnswer(inv -> {
            IncomeSource s = inv.getArgument(0);
            s.setId(7);
            return s;
        });

        IncomeSourceResponse response = service.create(1, new IncomeSourceRequest("  Salary "));

        assertEquals(new IncomeSourceResponse(7, "Salary"), response);
    }

    @Test
    void createDuplicateNameIs409() {
        when(userRepository.findById(1)).thenReturn(Optional.of(new User()));
        when(incomeSourceRepository.existsByUserIdAndName(1, "Salary")).thenReturn(true);

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> service.create(1, new IncomeSourceRequest("Salary")));

        assertEquals(HttpStatus.CONFLICT, statusOf(e));
        verify(incomeSourceRepository, never()).saveAndFlush(any());
    }

    @Test
    void createRaceOnUniqueConstraintIs409() {
        when(userRepository.findById(1)).thenReturn(Optional.of(new User()));
        when(incomeSourceRepository.saveAndFlush(any())).thenThrow(new DataIntegrityViolationException("dup"));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> service.create(1, new IncomeSourceRequest("Salary")));

        assertEquals(HttpStatus.CONFLICT, statusOf(e));
    }

    @Test
    void createUnknownUserIs401() {
        when(userRepository.findById(99)).thenReturn(Optional.empty());

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> service.create(99, new IncomeSourceRequest("Salary")));

        assertEquals(HttpStatus.UNAUTHORIZED, statusOf(e));
    }

    @Test
    void renameAnotherUsersSourceIs404() {
        when(incomeSourceRepository.findByIdAndUserId(5, 1)).thenReturn(Optional.empty());

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> service.rename(1, 5, new IncomeSourceRequest("Bonus")));

        assertEquals(HttpStatus.NOT_FOUND, statusOf(e));
    }

    @Test
    void renameToExistingNameIs409() {
        when(incomeSourceRepository.findByIdAndUserId(5, 1)).thenReturn(Optional.of(new IncomeSource()));
        when(incomeSourceRepository.existsByUserIdAndNameAndIdNot(1, "Bonus", 5)).thenReturn(true);

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> service.rename(1, 5, new IncomeSourceRequest("Bonus")));

        assertEquals(HttpStatus.CONFLICT, statusOf(e));
    }

    @Test
    void renameSavesTrimmedName() {
        IncomeSource source = new IncomeSource();
        source.setId(5);
        when(incomeSourceRepository.findByIdAndUserId(5, 1)).thenReturn(Optional.of(source));
        when(incomeSourceRepository.saveAndFlush(source)).thenReturn(source);

        IncomeSourceResponse response = service.rename(1, 5, new IncomeSourceRequest(" Bonus "));

        assertEquals(new IncomeSourceResponse(5, "Bonus"), response);
    }

    @Test
    void deleteAnotherUsersSourceIs404AndDeletesNothing() {
        when(incomeSourceRepository.findByIdAndUserId(5, 1)).thenReturn(Optional.empty());

        assertThrows(ResponseStatusException.class, () -> service.delete(1, 5));

        verify(incomeSourceRepository, never()).delete(any());
    }
}
