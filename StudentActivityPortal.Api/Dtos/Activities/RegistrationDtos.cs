using System.ComponentModel.DataAnnotations;

namespace StudentActivityPortal.Api.Dtos.Activities;

public class RegistrationResponseDto
{
    public int RegistrationId { get; set; }
    public int StudentId { get; set; }
    public string? StudentCode { get; set; }
    public string? StudentName { get; set; }
    public int ActivityId { get; set; }
    public string? ActivityName { get; set; }
    public DateTime RegisteredAt { get; set; }
    public string Status { get; set; } = null!;
    public bool IsPayed { get; set; }
    public bool? IsCharged { get; set; }
}

public class CreateRegistrationDto
{
    [Required]
    public int StudentId { get; set; }

    [Required]
    public int ActivityId { get; set; }
}

public class UpdateRegistrationStatusDto
{
    [Required]
    [MaxLength(30)]
    public string Status { get; set; } = null!;
}
