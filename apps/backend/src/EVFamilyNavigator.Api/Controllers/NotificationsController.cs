using EVFamilyNavigator.Application.DTOs;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
namespace EVFamilyNavigator.Api.Controllers;
[ApiController, Route("v1/notifications"), Authorize(Policy = "User")]
public sealed class NotificationsController : ControllerBase
{
    [HttpGet] public IActionResult List() => Ok(Array.Empty<NotificationDto>());
    [HttpPost("{id:guid}/read")] public IActionResult Read(Guid id) => Ok(new { id });
}
