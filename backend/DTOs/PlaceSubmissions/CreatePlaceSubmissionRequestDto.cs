namespace backend.DTOs.PlaceSubmissions
{
  public class CreatePlaceSubmissionRequestDto
  {
    public Guid? PlacePublicId { get; set; }
    public string? CategoryCode { get; set; }
    public string? Name { get; set; }
    public decimal? Latitude { get; set; }
    public decimal? Longitude { get; set; }
    public string? Address { get; set; }
    public string? Phone { get; set; }
    public string? Email { get; set; }
  }
}
